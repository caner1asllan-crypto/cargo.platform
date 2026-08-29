import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rental can start and complete after the handover checklist', () async {
    final backend = MockBackendState(clock: () => DateTime.utc(2026, 8, 15, 9));
    addTearDown(backend.dispose);
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final pricing = MockPricingRepository(backend: backend);
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    final booking = await bookings.createBooking(
      BookingDraft(
        vehicleId: 'clio-white',
        packageId: 'clio-white-3h',
        startAt: DateTime.utc(2026, 8, 15, 10),
      ),
    );
    await bookings.confirmBooking(booking.id);
    final rentals = MockRentalRepository(backend: backend);

    final prepared = await rentals.prepareRental(booking.id);
    final active = await rentals.startRental(prepared.id);
    final completed = await rentals.completeRental(
      active.id,
      const RentalCompletionChecklist(
        parkedInAllowedArea: true,
        personalBelongingsRemoved: true,
        keyLeftInside: true,
        windowsClosed: true,
        hasNewDamage: false,
        frontPhotoPath: 'demo/front.jpg',
        rearPhotoPath: 'demo/rear.jpg',
      ),
    );

    expect(active.status, RentalStatus.active);
    expect(completed.status, RentalStatus.completed);
    expect(await rentals.getActiveRental(), isNull);
    expect(
      (await bookings.getBookingById(booking.id))!.status,
      BookingStatus.completed,
    );
  });

  test('rental completion rejects missing handover photos', () async {
    final backend = MockBackendState(clock: () => DateTime.utc(2026, 8, 15, 9));
    addTearDown(backend.dispose);
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final pricing = MockPricingRepository(backend: backend);
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    final booking = await bookings.createBooking(
      BookingDraft(
        vehicleId: 'clio-white',
        packageId: 'clio-white-3h',
        startAt: DateTime.utc(2026, 8, 15, 10),
      ),
    );
    await bookings.confirmBooking(booking.id);
    final rentals = MockRentalRepository(backend: backend);
    final prepared = await rentals.prepareRental(booking.id);
    final active = await rentals.startRental(prepared.id);

    const missingRearPhoto = RentalCompletionChecklist(
      parkedInAllowedArea: true,
      personalBelongingsRemoved: true,
      keyLeftInside: true,
      windowsClosed: true,
      hasNewDamage: false,
      frontPhotoPath: 'demo/front.jpg',
      rearPhotoPath: '   ',
    );

    expect(missingRearPhoto.isReadyToComplete, isFalse);
    await expectLater(
      rentals.completeRental(active.id, missingRearPhoto),
      throwsA(
        isA<DataException>().having(
          (error) => error.code,
          'code',
          'checklist_incomplete',
        ),
      ),
    );
    expect((await rentals.getActiveRental())?.status, RentalStatus.active);
  });

  test('rental cannot complete before it becomes active', () async {
    final backend = MockBackendState(clock: () => DateTime.utc(2026, 8, 15, 9));
    addTearDown(backend.dispose);
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: MockPricingRepository(backend: backend),
    );
    final booking = await bookings.createBooking(
      BookingDraft(
        vehicleId: 'clio-white',
        packageId: 'clio-white-3h',
        startAt: DateTime.utc(2026, 8, 15, 10),
      ),
    );
    await bookings.confirmBooking(booking.id);
    final rentals = MockRentalRepository(backend: backend);
    final prepared = await rentals.prepareRental(booking.id);

    await expectLater(
      rentals.completeRental(
        prepared.id,
        const RentalCompletionChecklist(
          parkedInAllowedArea: true,
          personalBelongingsRemoved: true,
          keyLeftInside: true,
          windowsClosed: true,
          hasNewDamage: false,
          frontPhotoPath: 'demo/front.jpg',
          rearPhotoPath: 'demo/rear.jpg',
        ),
      ),
      throwsA(
        isA<DataException>().having(
          (error) => error.code,
          'code',
          'invalid_rental_state',
        ),
      ),
    );
    expect(
      (await rentals.getActiveRental())?.status,
      RentalStatus.awaitingVehicleAccess,
    );
  });
}
