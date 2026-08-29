import 'package:cargo_mobile/core/theme/app_theme.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/vehicle/vehicle_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'vehicle detail shows gallery, known damage and seven-day availability',
    (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final blockedFrom = today.add(const Duration(days: 2, hours: 12));
      final blockedTo = today.add(const Duration(days: 2, hours: 18));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            vehicleAvailabilityProvider.overrideWith((ref, request) async {
              return <VehicleAvailabilityWindow>[
                VehicleAvailabilityWindow(
                  id: 'detail-test-block',
                  vehicleId: request.vehicleId,
                  startAt: blockedFrom,
                  endAt: blockedTo,
                  status: VehicleAvailabilityStatus.reserved,
                ),
              ];
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const VehicleDetailScreen(vehicleId: 'clio-white'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byKey(const ValueKey('vehicle-gallery')), findsOneWidget);
      expect(find.text('1 / 6'), findsOneWidget);
      expect(find.text('Ön'), findsOneWidget);

      await tester.drag(
        find.byKey(const ValueKey('vehicle-gallery')),
        const Offset(-700, 0),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('2 / 6'), findsOneWidget);
      expect(find.text('Arka'), findsOneWidget);

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Mevcut Kusurlar'),
        420,
        scrollable: scrollable,
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('Sağ arka tamponda yüzeysel çizik'), findsOneWidget);
      expect(find.text('Sol ön jantta hafif sürtme izi'), findsOneWidget);
      expect(find.text('Ön tamponda küçük taş izi'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Müsaitlik'),
        420,
        scrollable: scrollable,
      );
      await tester.pump();

      expect(find.text('12:00 – 18:00 dolu'), findsOneWidget);
      expect(find.text('Tüm gün müsait'), findsNWidgets(6));
      expect(tester.takeException(), isNull);
    },
  );
}
