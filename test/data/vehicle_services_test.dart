import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockBackendState backend;

  setUp(() {
    backend = MockBackendState(clock: () => DateTime.utc(2026, 8, 15, 9));
  });

  tearDown(() => backend.dispose());

  test('location service returns all 15 live Van positions', () async {
    final service = MockVehicleLocationService(backend: backend);

    final positions = await service.getLatestPositions();

    expect(positions, hasLength(15));
    expect(
      positions.map((position) => position.vehicleId).toSet(),
      hasLength(15),
    );
    expect(
      positions.every(
        (position) => position.recordedAt == DateTime.utc(2026, 8, 15, 9),
      ),
      isTrue,
    );
  });

  test('mock vehicle access unlocks successfully', () async {
    final connectivity = MockVehicleConnectivityProvider(
      backend: backend,
      latency: Duration.zero,
    );
    final service = MockVehicleAccessService(
      connectivityProvider: connectivity,
      commandLatency: Duration.zero,
    );
    addTearDown(service.dispose);

    await service.unlockVehicle('clio-white');

    expect(service.getAccessState('clio-white'), VehicleAccessState.unlocked);
  });

  test('mock vehicle access exposes a recoverable failure', () async {
    backend.applyDemoSettings(const DemoSettings(unlockSucceeds: false));
    final connectivity = MockVehicleConnectivityProvider(
      backend: backend,
      latency: Duration.zero,
    );
    final service = MockVehicleAccessService(
      connectivityProvider: connectivity,
      commandLatency: Duration.zero,
    );
    addTearDown(service.dispose);

    expect(
      () => service.unlockVehicle('clio-white'),
      throwsA(isA<VehicleAccessException>()),
    );
  });
}
