import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime backendNow;
  late MockBackendState backend;
  late MockPricingRepository pricing;
  late MockBookingRepository bookings;
  late MockRentalRepository rentals;
  late MockAvailabilityRepository availability;
  late MockDamageRepository damages;

  setUp(() {
    backendNow = DateTime.utc(2026, 8, 15, 9);
    backend = MockBackendState(clock: () => backendNow);
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    pricing = MockPricingRepository(backend: backend);
    bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    availability = MockAvailabilityRepository(backend: backend);
    rentals = MockRentalRepository(
      backend: backend,
      pricingRepository: pricing,
      zoneRepository: MockZoneRepository(backend: backend),
    );
    damages = MockDamageRepository(backend: backend);
  });

  tearDown(() => backend.dispose());

  BookingDraft instantDraft({Duration duration = const Duration(hours: 1)}) {
    return BookingDraft(
      vehicleId: 'clio-white',
      packageId: 'clio-white-range',
      startAt: backendNow,
      endAt: backendNow.add(duration),
      reservationType: ReservationType.instant,
    );
  }

  BookingDraft scheduledDraft({
    required DateTime startAt,
    required DateTime endAt,
  }) {
    return BookingDraft(
      vehicleId: 'clio-white',
      packageId: 'clio-white-range',
      startAt: startAt,
      endAt: endAt,
      reservationType: ReservationType.scheduled,
    );
  }

  Future<Rental> activateInstantRental({
    Duration duration = const Duration(hours: 1),
  }) async {
    final booking = await bookings.createBooking(
      instantDraft(duration: duration),
    );
    await bookings.confirmBooking(booking.id);
    final prepared = await rentals.beginPickup(booking.id);
    return rentals.activateRental(prepared.id);
  }

  Matcher throwsDataCode(String code) {
    return throwsA(
      isA<DataException>().having((error) => error.code, 'code', code),
    );
  }

  const completedChecklist = RentalCompletionChecklist(
    parkedInAllowedArea: true,
    personalBelongingsRemoved: true,
    keyLeftInside: true,
    windowsClosed: true,
    hasNewDamage: false,
    frontPhotoPath: 'demo/front.jpg',
    rearPhotoPath: 'demo/rear.jpg',
    fuelLevel: 78,
  );

  group('reservation pickup windows', () {
    test(
      'instant reservation creates a configurable 15 minute window',
      () async {
        final booking = await bookings.createBooking(instantDraft());

        expect(booking.reservationType, ReservationType.instant);
        expect(booking.startAt, backendNow);
        expect(booking.pickupWindowStartsAt, backendNow);
        expect(
          booking.pickupWindowExpiresAt,
          backendNow.add(const Duration(minutes: 15)),
        );
        expect(
          booking.pickupWindowExpiresAt!.difference(booking.createdAt),
          const Duration(minutes: 15),
        );
        expect(booking.isPickupWindowActiveAt(backendNow), isTrue);
      },
    );

    test(
      'scheduled reservation stays reserved until its start and then activates pickup',
      () async {
        final startAt = backendNow.add(const Duration(hours: 2));
        final booking = await bookings.createBooking(
          scheduledDraft(
            startAt: startAt,
            endAt: startAt.add(const Duration(hours: 2)),
          ),
        );
        await bookings.confirmBooking(booking.id);

        expect(booking.pickupWindowStartsAt, startAt);
        expect(booking.isPickupWindowActiveAt(backendNow), isFalse);
        expect(
          (await bookings.refreshLifecycle()).single.effectiveReservationState,
          ReservationState.reserved,
        );

        backendNow = startAt;
        final activated = (await bookings.refreshLifecycle()).single;

        expect(activated.effectiveReservationState, ReservationState.pickup);
        expect(activated.isPickupWindowActiveAt(backendNow), isTrue);
      },
    );

    test('expired instant reservation releases the vehicle', () async {
      final booking = await bookings.createBooking(instantDraft());
      await bookings.confirmBooking(booking.id);

      backendNow = backendNow.add(const Duration(minutes: 16));
      final refreshed = (await bookings.refreshLifecycle()).single;

      expect(refreshed.status, BookingStatus.cancelled);
      expect(refreshed.effectiveReservationState, ReservationState.expired);
      expect(
        await availability.isAvailable(
          booking.vehicleId,
          startAt: booking.startAt,
          endAt: booking.estimatedEndAt,
        ),
        isTrue,
      );
    });

    test('scheduled reservation becomes no-show after pickup window', () async {
      final startAt = backendNow.add(const Duration(hours: 2));
      final booking = await bookings.createBooking(
        scheduledDraft(
          startAt: startAt,
          endAt: startAt.add(const Duration(hours: 1)),
        ),
      );
      await bookings.confirmBooking(booking.id);

      backendNow = startAt.add(const Duration(minutes: 16));
      final refreshed = (await bookings.refreshLifecycle()).single;

      expect(refreshed.status, BookingStatus.cancelled);
      expect(refreshed.effectiveReservationState, ReservationState.noShow);
    });
  });

  group('booking conflict prevention', () {
    test(
      'overlapping intervals are rejected while adjacent ranges are allowed',
      () async {
        final firstStart = backendNow.add(const Duration(hours: 1));
        final firstEnd = firstStart.add(const Duration(hours: 2));
        await bookings.createBooking(
          scheduledDraft(startAt: firstStart, endAt: firstEnd),
        );

        await expectLater(
          bookings.createBooking(
            scheduledDraft(
              startAt: firstStart.add(const Duration(hours: 1)),
              endAt: firstEnd.add(const Duration(hours: 1)),
            ),
          ),
          throwsDataCode('vehicle_unavailable'),
        );

        final adjacent = await bookings.createBooking(
          scheduledDraft(
            startAt: firstEnd,
            endAt: firstEnd.add(const Duration(hours: 1)),
          ),
        );
        expect(adjacent.startAt, firstEnd);
        expect(await bookings.getBookings(), hasLength(2));
      },
    );

    test('concurrent requests create exactly one reservation', () async {
      Future<Object> capture(Future<Object> operation) async {
        try {
          return await operation;
        } catch (error) {
          return error;
        }
      }

      final results = await Future.wait<Object>(<Future<Object>>[
        capture(bookings.createBooking(instantDraft())),
        capture(bookings.createBooking(instantDraft())),
      ]);

      expect(results.whereType<Booking>(), hasLength(1));
      expect(
        results.whereType<DataException>().single.code,
        'vehicle_unavailable',
      );
      expect(await bookings.getBookings(), hasLength(1));
    });
  });

  test('pickup and billable activation use the backend clock', () async {
    final booking = await bookings.createBooking(
      instantDraft(duration: const Duration(hours: 2)),
    );
    await bookings.confirmBooking(booking.id);

    final prepared = await rentals.beginPickup(booking.id);
    expect(prepared.status, RentalStatus.awaitingVehicleAccess);
    expect(
      (await bookings.getBookingById(booking.id))!.effectiveReservationState,
      ReservationState.pickup,
    );

    backendNow = backendNow.add(const Duration(minutes: 3));
    final active = await rentals.activateRental(prepared.id);

    expect(active.status, RentalStatus.active);
    expect(active.startedAt, backendNow);
    expect(active.billingStartedAt, backendNow);
    expect(
      (await bookings.getBookingById(booking.id))!.effectiveReservationState,
      ReservationState.active,
    );
  });

  test('pricing engine returns the least-cost covering combination', () async {
    final quote = await pricing.getRangeQuote(
      RentalQuoteRequest(
        vehicleId: 'clio-white',
        startAt: backendNow,
        endAt: backendNow.add(const Duration(minutes: 90)),
        reservationType: ReservationType.instant,
      ),
    );

    expect(quote.pricingPlan.perMinute, 4);
    expect(quote.pricingPlan.hourly, 229);
    expect(quote.pricingPlan.threeHour, 599);
    expect(quote.breakdown.packagePrice, 349);
    expect(quote.breakdown.serviceFee, 39);
    expect(quote.breakdown.tax, 78);
    expect(quote.breakdown.total, 466);
    expect(quote.breakdown.includedKm, 100);
    expect(quote.breakdown.deposit, 750);
  });

  group('rental extension', () {
    test(
      'active rental can be extended when the vehicle remains free',
      () async {
        final active = await activateInstantRental();
        final previousEnd = active.scheduledEndAt;

        final extension = await rentals.extendRental(
          active.id,
          const Duration(minutes: 30),
        );
        final updated = await rentals.getActiveRental();

        expect(extension.previousEndAt, previousEnd);
        expect(
          extension.newEndAt,
          previousEnd.add(const Duration(minutes: 30)),
        );
        expect(extension.additionalPrice, greaterThan(0));
        expect(updated!.scheduledEndAt, extension.newEndAt);
        expect(updated.extensionCount, 1);
        expect(backend.rentalExtensions, hasLength(1));
      },
    );

    test('next booking prevents an overlapping extension', () async {
      final current = await bookings.createBooking(instantDraft());
      final nextStart = current.estimatedEndAt;
      await bookings.createBooking(
        scheduledDraft(
          startAt: nextStart,
          endAt: nextStart.add(const Duration(hours: 1)),
        ),
      );
      await bookings.confirmBooking(current.id);
      final prepared = await rentals.beginPickup(current.id);
      final active = await rentals.activateRental(prepared.id);

      await expectLater(
        rentals.extendRental(active.id, const Duration(minutes: 30)),
        throwsDataCode('rental_extension_conflict'),
      );
      expect((await rentals.getActiveRental())!.scheduledEndAt, nextStart);
      expect(backend.rentalExtensions, isEmpty);
    });
  });

  group('drop-off zones and completion', () {
    test('rental cannot complete outside an enabled CarGo zone', () async {
      final active = await activateInstantRental();

      await expectLater(
        rentals.completeRentalInZone(
          active.id,
          completedChecklist,
          const GeoPoint(latitude: 39, longitude: 44),
        ),
        throwsDataCode('dropoff_outside_zone'),
      );
      expect((await rentals.getActiveRental())!.status, RentalStatus.active);
    });

    test('rental completes inside a configured Van drop-off zone', () async {
      final active = await activateInstantRental();

      final completed = await rentals.completeRentalInZone(
        active.id,
        completedChecklist,
        const GeoPoint(latitude: 38.49, longitude: 43.38),
      );

      expect(completed.status, RentalStatus.completed);
      expect(completed.completedAt, backendNow);
      expect(completed.dropoffZoneId, isNotNull);
      expect(await rentals.getActiveRental(), isNull);
      expect(
        (await bookings.getBookingById(
          completed.bookingId,
        ))!.effectiveReservationState,
        ReservationState.completed,
      );
    });
  });

  test('business availability block prevents booking until removed', () async {
    final startAt = backendNow.add(const Duration(hours: 1));
    final endAt = startAt.add(const Duration(hours: 3));
    final block = await availability.addBusinessBlock(
      AvailabilityBlockDraft(
        vehicleId: 'clio-white',
        startAt: startAt,
        endAt: endAt,
        status: VehicleAvailabilityStatus.businessBlock,
        reason: 'Rent-a-car operasyon rezervasyonu',
      ),
    );

    expect(block.businessManaged, isTrue);
    expect(
      await availability.isAvailable(
        'clio-white',
        startAt: startAt,
        endAt: endAt,
      ),
      isFalse,
    );
    await expectLater(
      bookings.createBooking(scheduledDraft(startAt: startAt, endAt: endAt)),
      throwsDataCode('vehicle_unavailable'),
    );

    await availability.removeBusinessBlock(block.id);
    expect(
      await availability.isAvailable(
        'clio-white',
        startAt: startAt,
        endAt: endAt,
      ),
      isTrue,
    );
  });

  test('known vehicle damage list exposes all active defect records', () async {
    final known = await damages.getVehicleDamages('clio-white');

    expect(known, hasLength(3));
    expect(
      known.map((damage) => damage.description),
      containsAll(<String>[
        'Sağ arka tamponda yüzeysel çizik',
        'Sol ön jantta hafif sürtme izi',
        'Ön tamponda küçük taş izi',
      ]),
    );
    expect(known.every((damage) => damage.photoPaths.isNotEmpty), isTrue);
    expect(
      known.every((damage) => damage.status == VehicleDamageStatus.known),
      isTrue,
    );
    expect(await damages.getVehicleDamages('egea-white'), isEmpty);
  });
}
