import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/booking.dart';
import '../../models/enums.dart';
import '../../models/pricing.dart';
import '../../models/rental_engine.dart';
import '../../models/vehicle.dart';
import '../../services/reservation_state_machine.dart';
import '../booking_repository.dart';
import '../pricing_repository.dart';

class MockBookingRepository implements BookingRepository {
  MockBookingRepository({
    required this.backend,
    required this.pricingRepository,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final PricingRepository pricingRepository;
  final Duration latency;

  @override
  Stream<List<Booking>> watchBookings() => backend.watchBookings();

  @override
  Future<List<Booking>> getBookings() async {
    await _wait();
    return backend.bookings;
  }

  @override
  Future<Booking?> getBookingById(String bookingId) async {
    await _wait();
    return backend.bookingById(bookingId);
  }

  @override
  Future<Booking> createBooking(BookingDraft draft) async {
    await _wait();
    return backend.runExclusive<Booking>(
      'vehicle-booking:${draft.vehicleId}',
      () async {
        final user = backend.currentUser;
        if (user == null) {
          throw const DataException(
            'Oturum bulunamadı.',
            code: 'unauthenticated',
          );
        }
        if (!user.canBook) throw const DriverVerificationRequiredException();

        final idempotencyKey = draft.idempotencyKey?.trim();
        if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
          final replay = backend.bookingByIdempotencyKey(idempotencyKey);
          if (replay != null) return replay;
        }

        Vehicle? vehicle;
        for (final item in MockData.vehicles) {
          if (item.id == draft.vehicleId) {
            vehicle = item;
            break;
          }
        }
        final operationalStatus = vehicle == null
            ? null
            : backend.settings.vehicleStatusOverrides[vehicle.id] ??
                  vehicle.status;
        if (vehicle == null || operationalStatus != VehicleStatus.available) {
          throw const DataException(
            'Araç şu anda müsait değil.',
            code: 'vehicle_unavailable',
          );
        }

        final createdAt = backend.now();
        final requestedDuration = draft.endAt?.difference(draft.startAt);
        final startAt = draft.reservationType == ReservationType.instant
            ? createdAt
            : draft.startAt;
        if (draft.reservationType != ReservationType.instant &&
            startAt.isBefore(createdAt)) {
          throw const DataException(
            'Rezervasyon başlangıcı geçmişte olamaz.',
            code: 'invalid_start_time',
          );
        }
        if (startAt.difference(createdAt) >
            backend.rentalEngineConfig.maximumAdvance) {
          throw const DataException(
            'Rezervasyon tarihi izin verilen aralığın dışında.',
            code: 'reservation_too_far',
          );
        }

        late final DateTime endAt;
        late final PriceBreakdown priceBreakdown;
        if (draft.endAt != null) {
          endAt = startAt.add(requestedDuration!);
          final quote = await pricingRepository.getRangeQuote(
            RentalQuoteRequest(
              vehicleId: draft.vehicleId,
              startAt: startAt,
              endAt: endAt,
              reservationType: draft.reservationType,
            ),
          );
          priceBreakdown = quote.breakdown;
        } else {
          final quote = await pricingRepository.getQuote(
            draft.vehicleId,
            draft.packageId,
          );
          endAt = startAt.add(quote.pricingPackage.actualDuration);
          priceBreakdown = quote.breakdown;
        }

        if (backend.hasBookingConflict(draft.vehicleId, startAt, endAt) ||
            backend.hasAvailabilityBlockConflict(
              draft.vehicleId,
              startAt,
              endAt,
            )) {
          throw const DataException(
            'Araç seçtiğiniz tarih aralığında müsait değil.',
            code: 'vehicle_unavailable',
          );
        }

        final pickupStartsAt = draft.reservationType == ReservationType.instant
            ? createdAt
            : startAt;
        final booking = Booking(
          id: backend.nextId('booking'),
          userId: user.id,
          vehicleId: draft.vehicleId,
          packageId: draft.packageId,
          startAt: startAt,
          estimatedEndAt: endAt,
          priceBreakdown: priceBreakdown,
          status: BookingStatus.awaitingPayment,
          createdAt: createdAt,
          reservationType: draft.reservationType,
          reservationState: ReservationState.reserved,
          pickupWindowStartsAt: pickupStartsAt,
          pickupWindowExpiresAt: pickupStartsAt.add(
            backend.rentalEngineConfig.pickupWindow,
          ),
          idempotencyKey: idempotencyKey,
        );
        backend.addBooking(booking);
        return booking;
      },
    );
  }

  @override
  Future<Booking> confirmBooking(String bookingId) async {
    await _wait();
    return backend.runExclusive<Booking>('booking:$bookingId', () {
      final booking = _requireBooking(bookingId);
      if (booking.status == BookingStatus.confirmed) return booking;
      if (booking.status != BookingStatus.awaitingPayment) {
        throw const DataException(
          'Rezervasyon onaylanabilecek durumda değil.',
          code: 'invalid_booking_state',
        );
      }
      final confirmed = booking.copyWith(
        status: BookingStatus.confirmed,
        reservationState: ReservationState.reserved,
      );
      backend.replaceBooking(confirmed);
      return confirmed;
    });
  }

  @override
  Future<Booking> activatePickup(String bookingId) async {
    await _wait();
    final initial = _requireBooking(bookingId);
    return backend.runExclusive<Booking>(
      'vehicle-booking:${initial.vehicleId}',
      () {
        final booking = _requireBooking(bookingId);
        if (booking.status != BookingStatus.confirmed) {
          throw const DataException(
            'Pickup için onaylı rezervasyon gerekiyor.',
            code: 'booking_not_confirmed',
          );
        }
        final instant = backend.now();
        final startsAt = booking.pickupWindowStartsAt ?? booking.startAt;
        final expiresAt =
            booking.pickupWindowExpiresAt ??
            startsAt.add(backend.rentalEngineConfig.pickupWindow);
        if (instant.isBefore(startsAt)) {
          throw const DataException(
            'Aracı teslim alma süresi henüz başlamadı.',
            code: 'pickup_not_started',
          );
        }
        if (!instant.isBefore(expiresAt)) {
          _expireBooking(booking);
          throw const DataException(
            'Aracı teslim alma süresi doldu.',
            code: 'pickup_window_expired',
          );
        }
        ReservationStateMachine.ensureTransition(
          booking.effectiveReservationState,
          ReservationState.pickup,
        );
        final pickup = booking.copyWith(
          reservationState: ReservationState.pickup,
          pickupStartedAt: booking.pickupStartedAt ?? instant,
        );
        backend.replaceBooking(pickup);
        return pickup;
      },
    );
  }

  @override
  Future<List<Booking>> refreshLifecycle() async {
    await _wait();
    final instant = backend.now();
    for (final snapshot in backend.bookings) {
      await backend.runExclusive<void>(
        'vehicle-booking:${snapshot.vehicleId}',
        () {
          final booking = backend.bookingById(snapshot.id);
          if (booking == null) return;
          if (booking.status == BookingStatus.awaitingPayment &&
              !instant.isBefore(
                booking.createdAt.add(backend.rentalEngineConfig.paymentHold),
              )) {
            backend.replaceBooking(
              booking.copyWith(
                status: BookingStatus.cancelled,
                reservationState: ReservationState.expired,
              ),
            );
            return;
          }
          if (booking.status != BookingStatus.confirmed) return;
          final startsAt = booking.pickupWindowStartsAt;
          final expiresAt = booking.pickupWindowExpiresAt;
          if (startsAt == null || expiresAt == null) return;
          if (!instant.isBefore(expiresAt)) {
            _expireBooking(booking);
            return;
          }
          if (!instant.isBefore(startsAt) &&
              booking.effectiveReservationState == ReservationState.reserved) {
            ReservationStateMachine.ensureTransition(
              ReservationState.reserved,
              ReservationState.pickup,
            );
            backend.replaceBooking(
              booking.copyWith(reservationState: ReservationState.pickup),
            );
          }
        },
      );
    }
    return backend.bookings;
  }

  @override
  Future<void> cancelBooking(String bookingId) async {
    await _wait();
    await backend.runExclusive<void>('booking:$bookingId', () {
      final booking = _requireBooking(bookingId);
      if (booking.status == BookingStatus.cancelled) return;
      if (booking.status != BookingStatus.awaitingPayment &&
          booking.status != BookingStatus.confirmed) {
        throw const DataException(
          'Rezervasyon iptal edilebilecek durumda değil.',
          code: 'invalid_booking_state',
        );
      }
      ReservationStateMachine.ensureTransition(
        booking.effectiveReservationState,
        ReservationState.cancelled,
      );
      backend.replaceBooking(
        booking.copyWith(
          status: BookingStatus.cancelled,
          reservationState: ReservationState.cancelled,
        ),
      );
    });
  }

  void _expireBooking(Booking booking) {
    final expiredState = booking.reservationType == ReservationType.instant
        ? ReservationState.expired
        : ReservationState.noShow;
    ReservationStateMachine.ensureTransition(
      booking.effectiveReservationState,
      expiredState,
    );
    backend.replaceBooking(
      booking.copyWith(
        status: BookingStatus.cancelled,
        reservationState: expiredState,
      ),
    );
  }

  Booking _requireBooking(String id) {
    final booking = backend.bookingById(id);
    if (booking == null) {
      throw const DataException(
        'Rezervasyon bulunamadı.',
        code: 'booking_not_found',
      );
    }
    return booking;
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
