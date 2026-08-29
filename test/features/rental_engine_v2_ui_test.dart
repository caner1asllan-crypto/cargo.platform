import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:cargo_mobile/features/booking/booking_screen.dart';
import 'package:cargo_mobile/features/booking/booking_success_screen.dart';
import 'package:cargo_mobile/features/rental/vehicle_access_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('booking UI exposes V2 type, interval and range pricing', (
    tester,
  ) async {
    final backend = MockBackendState();
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [mockBackendStateProvider.overrideWithValue(backend)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const BookingScreen(vehicleId: 'clio-white'),
        ),
      ),
    );
    for (var attempt = 0; attempt < 8; attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text('15 Dakika Ayır').evaluate().isNotEmpty) break;
    }
    expect(
      find.byKey(const ValueKey('reservation-type-selector')),
      findsOneWidget,
    );
    expect(find.text('Şimdi'), findsWidgets);
    expect(find.text('Planla'), findsOneWidget);
    expect(find.text('Çok Gün'), findsOneWidget);
    expect(find.text('Başlangıç'), findsOneWidget);
    expect(find.text('Bitiş'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('15 Dakika Ayır'), 420);
    expect(find.text('En uygun CarGo paket kombinasyonu'), findsOneWidget);
    expect(find.text('15 Dakika Ayır'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('confirmed instant booking displays a live pickup countdown', (
    tester,
  ) async {
    final now = DateTime.now();
    final backend = MockBackendState(clock: () => now);
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final pricing = MockPricingRepository(backend: backend);
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    await tester.runAsync(() async {
      final booking = await bookings.createBooking(
        BookingDraft(
          vehicleId: 'clio-white',
          packageId: 'clio-white-1h',
          startAt: now,
          endAt: now.add(const Duration(hours: 1)),
          reservationType: ReservationType.instant,
        ),
      );
      await bookings.confirmBooking(booking.id);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockBackendStateProvider.overrideWithValue(backend),
          bookingRepositoryProvider.overrideWithValue(bookings),
          pricingRepositoryProvider.overrideWithValue(pricing),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const BookingSuccessScreen(vehicleId: 'clio-white'),
        ),
      ),
    );
    for (var attempt = 0; attempt < 8; attempt++) {
      await tester.pump(const Duration(milliseconds: 200));
      if (find
          .byKey(const ValueKey('pickup-countdown'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }

    expect(find.text('Araç sizin için ayrıldı'), findsOneWidget);
    expect(find.byKey(const ValueKey('pickup-countdown')), findsOneWidget);
    expect(find.textContaining('dk yürüme'), findsOneWidget);
    expect(find.text('Aracı Teslim Al'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('pickup inspection must finish before keyless unlock', (
    tester,
  ) async {
    final backend = MockBackendState();
    backend.applyDemoSettings(const DemoSettings(userIsVerified: true));
    final pricing = MockPricingRepository(backend: backend);
    final bookings = MockBookingRepository(
      backend: backend,
      pricingRepository: pricing,
    );
    final now = backend.now();
    await tester.runAsync(() async {
      final booking = await bookings.createBooking(
        BookingDraft(
          vehicleId: 'clio-white',
          packageId: 'clio-white-1h',
          startAt: now,
          endAt: now.add(const Duration(hours: 1)),
          reservationType: ReservationType.instant,
        ),
      );
      await bookings.confirmBooking(booking.id);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mockBackendStateProvider.overrideWithValue(backend),
          bookingRepositoryProvider.overrideWithValue(bookings),
          pricingRepositoryProvider.overrideWithValue(pricing),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const VehicleAccessScreen(),
        ),
      ),
    );
    for (var attempt = 0; attempt < 12; attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find
          .byKey(const ValueKey('pickup-inspection'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }

    expect(find.byKey(const ValueKey('pickup-inspection')), findsOneWidget);
    expect(find.text('Mevcut kusurlar (3)'), findsOneWidget);
    expect(find.text('Araç Açıldı'), findsNothing);

    await tester.tap(find.text('Mevcut kusurları inceledim'));
    await tester.scrollUntilVisible(find.text('Hayır'), 300);
    await tester.tap(find.text('Hayır'));
    await tester.scrollUntilVisible(
      find.text('Kiralama koşullarını ve araç durumunu onaylıyorum'),
      300,
    );
    await tester.tap(
      find.text('Kiralama koşullarını ve araç durumunu onaylıyorum'),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('unlock-after-inspection-button')),
    );
    await tester.tap(
      find.byKey(const ValueKey('unlock-after-inspection-button')),
    );
    for (var attempt = 0; attempt < 12; attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text('Araç Açıldı').evaluate().isNotEmpty) break;
    }

    expect(find.text('Araç Açıldı'), findsOneWidget);
    expect(find.byKey(const ValueKey('start-rental-button')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
