import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/booking.dart';
import '../../models/enums.dart';
import '../../models/geo_point.dart';
import '../../models/pricing.dart';
import '../../models/rental.dart';
import '../../models/rental_engine.dart';
import '../../services/reservation_state_machine.dart';
import '../pricing_repository.dart';
import '../rental_repository.dart';
import '../zone_repository.dart';
import 'mock_pricing_repository.dart';
import 'mock_zone_repository.dart';

class MockRentalRepository implements RentalRepository {
  MockRentalRepository({
    required this.backend,
    PricingRepository? pricingRepository,
    ZoneRepository? zoneRepository,
    this.latency = Duration.zero,
  }) : pricingRepository =
           pricingRepository ?? MockPricingRepository(backend: backend),
       zoneRepository = zoneRepository ?? MockZoneRepository(backend: backend);

  final MockBackendState backend;
  final PricingRepository pricingRepository;
  final ZoneRepository zoneRepository;
  final Duration latency;

  @override
  Stream<Rental?> watchActiveRental() => backend.watchActiveRental();

  @override
  Future<Rental?> getActiveRental() async {
    await _wait();
    return backend.activeRental;
  }

  @override
  Future<Rental> prepareRental(String bookingId) async {
    await _wait();
    final booking = _requireBooking(bookingId);
    if (booking.status != BookingStatus.confirmed) {
      throw const DataException(
        'Rezervasyon henüz onaylanmadı.',
        code: 'booking_not_confirmed',
      );
    }
    return _createOrReuseRental(booking);
  }

  @override
  Future<Rental> beginPickup(String bookingId) async {
    await _wait();
    final snapshot = _requireBooking(bookingId);
    final booking = await backend.runExclusive<Booking>(
      'vehicle-booking:${snapshot.vehicleId}',
      () {
        final current = _requireBooking(bookingId);
        if (current.status != BookingStatus.confirmed) {
          throw const DataException(
            'Pickup için onaylı rezervasyon gerekiyor.',
            code: 'booking_not_confirmed',
          );
        }
        final instant = backend.now();
        if (!current.isPickupWindowActiveAt(instant)) {
          final expiresAt = current.pickupWindowExpiresAt;
          throw DataException(
            expiresAt != null && !instant.isBefore(expiresAt)
                ? 'Aracı teslim alma süresi doldu.'
                : 'Aracı teslim alma süresi henüz başlamadı.',
            code: expiresAt != null && !instant.isBefore(expiresAt)
                ? 'pickup_window_expired'
                : 'pickup_not_started',
          );
        }
        ReservationStateMachine.ensureTransition(
          current.effectiveReservationState,
          ReservationState.pickup,
        );
        final pickup = current.copyWith(
          reservationState: ReservationState.pickup,
          pickupStartedAt: current.pickupStartedAt ?? instant,
        );
        backend.replaceBooking(pickup);
        return pickup;
      },
    );
    return _createOrReuseRental(booking);
  }

  Future<Rental> _createOrReuseRental(Booking booking) {
    return backend.runExclusive<Rental>('active-rental', () {
      final existing = backend.activeRental;
      if (existing != null) {
        if (existing.bookingId == booking.id) return existing;
        throw const DataException(
          'Devam eden başka bir kiralamanız bulunuyor.',
          code: 'active_rental_exists',
        );
      }
      final rental = Rental(
        id: backend.nextId('rental'),
        bookingId: booking.id,
        userId: booking.userId,
        vehicleId: booking.vehicleId,
        status: RentalStatus.awaitingVehicleAccess,
        startAt: booking.startAt,
        scheduledEndAt: booking.estimatedEndAt,
        usagePrice: booking.priceBreakdown.packagePrice,
      );
      backend.setActiveRental(rental);
      return rental;
    });
  }

  @override
  Future<Rental> startRental(String rentalId) async {
    await _wait();
    return _activate(rentalId, requirePickupWindow: false);
  }

  @override
  Future<Rental> activateRental(String rentalId) async {
    await _wait();
    return _activate(rentalId, requirePickupWindow: true);
  }

  Future<Rental> _activate(
    String rentalId, {
    required bool requirePickupWindow,
  }) {
    return backend.runExclusive<Rental>('active-rental', () {
      final rental = _requireActiveRental(rentalId);
      if (rental.status == RentalStatus.active) return rental;
      if (rental.status != RentalStatus.awaitingVehicleAccess &&
          rental.status != RentalStatus.ready) {
        throw const DataException(
          'Kiralama başlatılabilecek durumda değil.',
          code: 'invalid_rental_state',
        );
      }
      final booking = _requireBooking(rental.bookingId);
      if (requirePickupWindow) {
        if (booking.effectiveReservationState != ReservationState.pickup ||
            !booking.isPickupWindowActiveAt(backend.now())) {
          throw const DataException(
            'Aktif pickup süresi olmadan kiralama başlatılamaz.',
            code: 'pickup_window_inactive',
          );
        }
        ReservationStateMachine.ensureTransition(
          booking.effectiveReservationState,
          ReservationState.active,
        );
      }

      final active = rental.copyWith(
        status: RentalStatus.active,
        startedAt: rental.startedAt ?? backend.now(),
      );
      backend.setActiveRental(active);
      backend.replaceBooking(
        booking.copyWith(
          status: BookingStatus.active,
          reservationState: ReservationState.active,
        ),
      );
      return active;
    });
  }

  @override
  Future<RentalExtension> extendRental(
    String rentalId,
    Duration extension,
  ) async {
    await _wait();
    final snapshot = _requireActiveRental(rentalId);
    if (!backend.rentalEngineConfig.extensionOptionsMinutes.contains(
      extension.inMinutes,
    )) {
      throw const DataException(
        'Bu uzatma süresi desteklenmiyor.',
        code: 'invalid_extension_duration',
      );
    }
    return backend.runExclusive<RentalExtension>(
      'vehicle-booking:${snapshot.vehicleId}',
      () async {
        final rental = _requireActiveRental(rentalId);
        if (rental.status != RentalStatus.active) {
          throw const DataException(
            'Yalnız aktif kiralama uzatılabilir.',
            code: 'invalid_rental_state',
          );
        }
        final previousEndAt = rental.scheduledEndAt;
        final newEndAt = previousEndAt.add(extension);
        if (newEndAt.difference(rental.billingStartedAt) >
            backend.rentalEngineConfig.maximumRental) {
          throw const DataException(
            'Maksimum kiralama süresi aşılıyor.',
            code: 'maximum_rental_duration_exceeded',
          );
        }
        if (backend.hasBookingConflict(
              rental.vehicleId,
              previousEndAt,
              newEndAt,
              excludingBookingId: rental.bookingId,
            ) ||
            backend.hasAvailabilityBlockConflict(
              rental.vehicleId,
              previousEndAt,
              newEndAt,
            )) {
          throw const DataException(
            'Araç sonraki rezervasyon nedeniyle uzatılamıyor.',
            code: 'rental_extension_conflict',
          );
        }

        final quote = await pricingRepository.getRangeQuote(
          RentalQuoteRequest(
            vehicleId: rental.vehicleId,
            startAt: previousEndAt,
            endAt: newEndAt,
          ),
        );
        final extensionRecord = RentalExtension(
          id: backend.nextId('rental-extension'),
          rentalId: rental.id,
          previousEndAt: previousEndAt,
          newEndAt: newEndAt,
          additionalPrice: quote.breakdown.total,
          createdAt: backend.now(),
        );
        backend.addRentalExtension(extensionRecord);
        backend.setActiveRental(
          rental.copyWith(
            scheduledEndAt: newEndAt,
            usagePrice: rental.usagePrice + quote.breakdown.total,
            extensionCount: rental.extensionCount + 1,
          ),
        );

        final booking = _requireBooking(rental.bookingId);
        final oldPrice = booking.priceBreakdown;
        backend.replaceBooking(
          booking.copyWith(
            estimatedEndAt: newEndAt,
            priceBreakdown: PriceBreakdown(
              packagePrice:
                  oldPrice.packagePrice + quote.breakdown.packagePrice,
              serviceFee: oldPrice.serviceFee + quote.breakdown.serviceFee,
              reservationFee:
                  oldPrice.reservationFee + quote.breakdown.reservationFee,
              discount: oldPrice.discount + quote.breakdown.discount,
              deposit: oldPrice.deposit,
              tax: oldPrice.tax + quote.breakdown.tax,
              total: oldPrice.total + quote.breakdown.total,
              includedKm: oldPrice.includedKm + quote.breakdown.includedKm,
              extraKmPrice: oldPrice.extraKmPrice,
              currencyCode: oldPrice.currencyCode,
              isDemoPrice: oldPrice.isDemoPrice,
            ),
          ),
        );
        return extensionRecord;
      },
    );
  }

  @override
  Future<Rental> completeRental(
    String rentalId,
    RentalCompletionChecklist checklist, {
    GeoPoint? dropoffLocation,
  }) async {
    await _wait();
    String? zoneId;
    if (dropoffLocation != null &&
        backend.rentalEngineConfig.requireDropoffZone) {
      zoneId = await _requireDropoffZone(rentalId, dropoffLocation);
    }
    return _complete(rentalId, checklist, dropoffZoneId: zoneId);
  }

  @override
  Future<Rental> completeRentalInZone(
    String rentalId,
    RentalCompletionChecklist checklist,
    GeoPoint dropoffLocation,
  ) async {
    await _wait();
    final zoneId = await _requireDropoffZone(rentalId, dropoffLocation);
    return _complete(rentalId, checklist, dropoffZoneId: zoneId);
  }

  Future<String> _requireDropoffZone(
    String rentalId,
    GeoPoint dropoffLocation,
  ) async {
    final rental = _requireActiveRental(rentalId);
    String? providerId;
    for (final vehicle in MockData.vehicles) {
      if (vehicle.id == rental.vehicleId) {
        providerId = vehicle.providerId;
        break;
      }
    }
    final eligibility = await zoneRepository.evaluateDropoff(
      location: dropoffLocation,
      at: backend.now(),
      providerId: providerId,
    );
    if (!eligibility.allowed || eligibility.zone == null) {
      throw const DataException(
        'Kiralamayı bu konumda bitiremezsiniz.',
        code: 'dropoff_outside_zone',
      );
    }
    return eligibility.zone!.id;
  }

  Future<Rental> _complete(
    String rentalId,
    RentalCompletionChecklist checklist, {
    String? dropoffZoneId,
  }) {
    return backend.runExclusive<Rental>('active-rental', () {
      final rental = _requireActiveRental(rentalId);
      if (rental.status != RentalStatus.active) {
        throw const DataException(
          'Kiralama bitirilebilecek durumda değil.',
          code: 'invalid_rental_state',
        );
      }
      if (!checklist.isReadyToComplete) {
        throw const DataException(
          'Kiralama bitirme kontrol listesini tamamlayın.',
          code: 'checklist_incomplete',
        );
      }
      final booking = _requireBooking(rental.bookingId);
      ReservationStateMachine.ensureTransition(
        booking.effectiveReservationState,
        ReservationState.returnPending,
      );
      ReservationStateMachine.ensureTransition(
        ReservationState.returnPending,
        ReservationState.completed,
      );
      final completed = rental.copyWith(
        status: RentalStatus.completed,
        completedAt: backend.now(),
        dropoffZoneId: dropoffZoneId,
      );
      backend.replaceBooking(
        booking.copyWith(
          status: BookingStatus.completed,
          reservationState: ReservationState.completed,
        ),
      );
      backend.setActiveRental(null);
      return completed;
    });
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

  Rental _requireActiveRental(String id) {
    final rental = backend.activeRental;
    if (rental == null || rental.id != id) {
      throw const DataException(
        'Aktif kiralama bulunamadı.',
        code: 'rental_not_found',
      );
    }
    return rental;
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
