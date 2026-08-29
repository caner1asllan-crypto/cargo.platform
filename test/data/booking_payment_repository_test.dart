import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockBackendState backend;
  late MockPricingRepository pricingRepository;
  late MockBookingRepository bookingRepository;
  late MockPaymentRepository paymentRepository;

  setUp(() {
    backend = MockBackendState(clock: () => DateTime.utc(2026, 8, 15, 9));
    pricingRepository = MockPricingRepository(backend: backend);
    bookingRepository = MockBookingRepository(
      backend: backend,
      pricingRepository: pricingRepository,
    );
    paymentRepository = MockPaymentRepository(
      backend: backend,
      bookingRepository: bookingRepository,
    );
  });

  tearDown(() => backend.dispose());

  BookingDraft draft() => BookingDraft(
    vehicleId: 'clio-white',
    packageId: 'clio-white-3h',
    startAt: DateTime.utc(2026, 8, 16, 10),
  );

  test('unverified user cannot create a booking', () async {
    expect(
      () => bookingRepository.createBooking(draft()),
      throwsA(isA<DriverVerificationRequiredException>()),
    );
  });

  test('verified user gets a correctly calculated quote and booking', () async {
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));

    final quote = await pricingRepository.getQuote(
      'clio-white',
      'clio-white-3h',
    );
    final booking = await bookingRepository.createBooking(draft());

    expect(quote.pricingPackage.price, 599);
    expect(quote.breakdown.serviceFee, 39);
    expect(quote.breakdown.tax, 128);
    expect(quote.breakdown.total, 766);
    expect(booking.priceBreakdown.total, 766);
    expect(booking.status, BookingStatus.awaitingPayment);
    expect(
      booking.estimatedEndAt.difference(booking.startAt),
      const Duration(hours: 3),
    );
  });

  test('successful mock payment confirms the booking', () async {
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final booking = await bookingRepository.createBooking(draft());

    final payment = await paymentRepository.processPayment(
      PaymentRequest(
        bookingId: booking.id,
        paymentMethodId: 'demo-visa-4242',
        amount: booking.priceBreakdown.total,
      ),
    );

    expect(payment.status, PaymentStatus.succeeded);
    expect(
      (await bookingRepository.getBookingById(booking.id))!.status,
      BookingStatus.confirmed,
    );
  });

  test('failed payment scenario leaves booking awaiting payment', () async {
    backend.applyDemoSettings(
      const DemoSettings(userIsVerified: true, paymentSucceeds: false),
    );
    final booking = await bookingRepository.createBooking(draft());

    final payment = await paymentRepository.processPayment(
      PaymentRequest(
        bookingId: booking.id,
        paymentMethodId: 'demo-visa-4242',
        amount: booking.priceBreakdown.total,
      ),
    );

    expect(payment.status, PaymentStatus.failed);
    expect(
      (await bookingRepository.getBookingById(booking.id))!.status,
      BookingStatus.awaitingPayment,
    );
  });

  test(
    'booking lifecycle drives vehicle availability and prevents duplicates',
    () async {
      backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
      final vehicles = MockVehicleRepository(backend: backend);
      final rentals = MockRentalRepository(backend: backend);

      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.available,
      );

      final cancelled = await bookingRepository.createBooking(draft());
      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.reserved,
      );
      await expectLater(
        bookingRepository.createBooking(draft()),
        throwsA(
          isA<DataException>().having(
            (error) => error.code,
            'code',
            'vehicle_unavailable',
          ),
        ),
      );

      await bookingRepository.cancelBooking(cancelled.id);
      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.available,
      );

      final booking = await bookingRepository.createBooking(draft());
      await bookingRepository.confirmBooking(booking.id);
      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.reserved,
      );

      final prepared = await rentals.prepareRental(booking.id);
      await rentals.startRental(prepared.id);
      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.inUse,
      );

      await rentals.completeRental(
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
      );
      expect(
        (await vehicles.getVehicleById('clio-white'))!.status,
        VehicleStatus.available,
      );
    },
  );

  test('concurrent booking requests reserve a vehicle only once', () async {
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));

    Future<Object> capture(Future<Object> operation) async {
      try {
        return await operation;
      } catch (error) {
        return error;
      }
    }

    final results = await Future.wait<Object>(<Future<Object>>[
      capture(bookingRepository.createBooking(draft())),
      capture(bookingRepository.createBooking(draft())),
    ]);

    expect(results.whereType<Booking>(), hasLength(1));
    expect(
      results.whereType<DataException>().single.code,
      'vehicle_unavailable',
    );
    expect(await bookingRepository.getBookings(), hasLength(1));
  });

  test('repeated payment key returns one successful transaction', () async {
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final booking = await bookingRepository.createBooking(draft());
    final request = PaymentRequest(
      bookingId: booking.id,
      paymentMethodId: 'demo-visa-4242',
      amount: booking.priceBreakdown.total,
      idempotencyKey: 'test-payment-${booking.id}',
    );

    final results =
        await Future.wait<PaymentTransaction>(<Future<PaymentTransaction>>[
          paymentRepository.processPayment(request),
          paymentRepository.processPayment(request),
        ]);

    expect(results.first.id, results.last.id);
    expect(await paymentRepository.getTransactions(), hasLength(1));
    expect(
      (await bookingRepository.getBookingById(booking.id))!.status,
      BookingStatus.confirmed,
    );
  });
}
