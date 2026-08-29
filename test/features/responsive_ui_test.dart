import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/features/booking/booking_screen.dart';
import 'package:cargo_mobile/features/onboarding/welcome_screen.dart';
import 'package:cargo_mobile/features/rental/rental_completed_screen.dart';
import 'package:cargo_mobile/features/vehicle/vehicle_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const smallPhoneSize = Size(375, 667);

  void configureSmallPhone(WidgetTester tester) {
    tester.view
      ..physicalSize = smallPhoneSize
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget testApp(Widget home) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) {
          final mediaQuery = MediaQuery.of(context);
          return MediaQuery(
            data: mediaQuery.copyWith(
              textScaler: const TextScaler.linear(1.35),
            ),
            child: child!,
          );
        },
        home: home,
      ),
    );
  }

  testWidgets('welcome remains scrollable on a small phone at 135% text', (
    tester,
  ) async {
    configureSmallPhone(tester);
    await tester.pumpWidget(testApp(const WelcomeScreen()));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Demo haritayı keşfet'));
    await tester.pump();
    expect(find.text('Devam Et'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('booking content adapts to 135% text', (tester) async {
    configureSmallPhone(tester);
    await tester.pumpWidget(
      testApp(const BookingScreen(vehicleId: 'clio-white')),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Renault Clio'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verification requirement sheet fits a small phone', (
    tester,
  ) async {
    configureSmallPhone(tester);
    await tester.pumpWidget(
      testApp(const VehicleDetailScreen(vehicleId: 'clio-white')),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const ValueKey('reserve-button')));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Sürücü doğrulamanızı tamamlayın'), findsOneWidget);
    expect(find.text('Doğrulamayı Başlat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rental receipt sheet is scroll-safe at 135% text', (
    tester,
  ) async {
    configureSmallPhone(tester);
    await tester.pumpWidget(testApp(const RentalCompletedScreen()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Kiralama Özeti'));
    await tester.pump();
    await tester.tap(find.text('Kiralama Özeti'));
    await tester.pumpAndSettle();

    expect(find.text('Teslim fotoğrafları'), findsOneWidget);
    expect(find.text('Kapat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
