import 'dart:async';

import 'package:cargo_mobile/data/mock/mock_data.dart';
import 'package:cargo_mobile/data/models/vehicle.dart';
import 'package:cargo_mobile/features/map/map_vehicle_source_buffer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'late native source receives vehicles staged during cold start',
    () async {
      final buffer = MapVehicleSourceBuffer();
      final writes = <List<Vehicle>>[];

      buffer.stage(MockData.vehicles);
      expect(writes, isEmpty);

      await buffer.attach((vehicles) async => writes.add(vehicles));

      expect(writes, hasLength(1));
      expect(writes.single, hasLength(15));
    },
  );

  test('update arriving during source write is not lost', () async {
    final buffer = MapVehicleSourceBuffer();
    final firstWriteStarted = Completer<void>();
    final releaseFirstWrite = Completer<void>();
    final writes = <List<Vehicle>>[];

    buffer.stage(MockData.vehicles.take(1));
    final attach = buffer.attach((vehicles) async {
      writes.add(vehicles);
      if (writes.length == 1) {
        firstWriteStarted.complete();
        await releaseFirstWrite.future;
      }
    });

    await firstWriteStarted.future;
    buffer.stage(MockData.vehicles);
    releaseFirstWrite.complete();
    await attach;

    expect(writes.last, hasLength(15));
  });
}
