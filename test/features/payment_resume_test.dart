import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:cargo_mobile/features/payment/payment_screen.dart';
import 'package:cargo_mobile/features/reservations/reservations_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('awaiting payment action reuses the existing booking', (
    tester,
  ) async {
    final backend = MockBackendState();
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final pricing = MockPricingRepository(backend: backend);
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    final payments = MockPaymentRepository(
      backend: backend,
      bookingRepository: bookings,
    );
    final vehicles = MockVehicleRepository(backend: backend);
    final existing = (await tester.runAsync(
      () => bookings.createBooking(
        BookingDraft(
          vehicleId: 'clio-white',
          packageId: 'clio-white-3h',
          startAt: DateTime.now().add(const Duration(hours: 1)),
        ),
      ),
    ))!;

    final router = GoRouter(
      initialLocation: '/reservations',
      routes: [
        GoRoute(
          path: '/reservations',
          builder: (_, _) => const ReservationsScreen(),
        ),
        GoRoute(
          path: '/payment/:vehicleId/:packageId',
          builder: (_, state) => PaymentScreen(
            vehicleId: state.pathParameters['vehicleId']!,
            packageId: state.pathParameters['packageId']!,
            bookingId: state.uri.queryParameters['bookingId'],
          ),
        ),
        GoRoute(
          path: '/booking-success/:vehicleId',
          builder: (_, _) => const Scaffold(body: Text('booking-success')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockBackendStateProvider.overrideWithValue(backend),
          pricingRepositoryProvider.overrideWithValue(pricing),
          bookingRepositoryProvider.overrideWithValue(bookings),
          paymentRepositoryProvider.overrideWithValue(payments),
          vehicleRepositoryProvider.overrideWithValue(vehicles),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('Yaklaşan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ödemeye Devam Et'));
    await tester.pumpAndSettle();
    for (var index = 0; index < 4; index++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Ödeme'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pay-button')),
      260,
    );
    await tester.tap(find.byKey(const ValueKey('pay-button')));
    for (var index = 0; index < 5; index++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('booking-success'), findsOneWidget);
    expect(backend.bookings, hasLength(1));
    expect(backend.bookings.single.id, existing.id);
    expect(backend.bookings.single.status, BookingStatus.confirmed);

    // Release StreamProvider subscriptions before closing the in-memory
    // backend's broadcast controllers.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    router.dispose();
    await backend.dispose();
  });
}
