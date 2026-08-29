import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/data/mock/mock_data.dart';
import 'package:cargo_mobile/features/map/map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('map nearby vehicle selection opens preview sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.light, home: MapScreen()),
      ),
    );
    for (var attempt = 0; attempt < 6; attempt++) {
      await tester.pump(const Duration(milliseconds: 250));
      if (find.text('15 araç müsait').evaluate().isNotEmpty) break;
    }

    expect(find.text('15 araç müsait'), findsOneWidget);
    await tester.drag(find.text('Yakınındaki Araçlar'), const Offset(0, -280));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('vehicle-row-clio-white')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('vehicle-preview-clio-white')),
      findsOneWidget,
    );
    expect(find.text('Renault Clio Touch'), findsOneWidget);
    expect(find.text('2024 • Beyaz • Ekonomi'), findsOneWidget);
    expect(find.text('Yakıt %82'), findsOneWidget);
    expect(find.text('510 km menzil'), findsOneWidget);
    expect(find.text('320 m'), findsOneWidget);
    expect(find.text('5 dk yürüme'), findsOneWidget);
    expect(find.text('Van Premium Rent a Car'), findsOneWidget);
    expect(find.text('1 Saat'), findsOneWidget);
    expect(find.text('3 Saat'), findsOneWidget);
    expect(find.text('6 Saat'), findsOneWidget);
    expect(find.text('24 Saat'), findsOneWidget);
    expect(find.text('₺229'), findsWidgets);
    expect(find.text('₺599'), findsOneWidget);
    expect(find.text('₺949'), findsOneWidget);
    expect(find.text('₺1590'), findsOneWidget);
    expect(find.text('Aracı İncele'), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(
      tester.element(find.byKey(const ValueKey('vehicle-preview-clio-white'))),
    ).pop();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('vehicle-preview-clio-white')),
      findsNothing,
    );

    await tester.tap(find.byKey(const ValueKey('vehicle-row-clio-white')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('vehicle-preview-clio-white')),
      findsOneWidget,
    );
  });

  testWidgets('vehicle preview stays scroll-safe on a small phone', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            );
          },
          home: Scaffold(
            body: VehiclePreviewSheet(vehicle: MockData.vehicles.first),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Aracı İncele'));
    await tester.pump();
    expect(find.text('Fiyat Seçenekleri'), findsOneWidget);
    expect(find.text('Aracı İncele'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
