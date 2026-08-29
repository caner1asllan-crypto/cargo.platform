import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/enums.dart';
import '../vehicle_location_service.dart';

class MockVehicleLocationService implements VehicleLocationService {
  MockVehicleLocationService({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<VehiclePosition>> getLatestPositions() async {
    await Future<void>.delayed(latency);
    final recordedAt = backend.now();
    return MockData.vehicles
        .where((vehicle) {
          final status =
              backend.settings.vehicleStatusOverrides[vehicle.id] ??
              vehicle.status;
          return status != VehicleStatus.offline &&
              status != VehicleStatus.maintenance;
        })
        .map(
          (vehicle) => VehiclePosition(
            vehicleId: vehicle.id,
            position: vehicle.position,
            recordedAt: recordedAt,
            heading: 0,
            speedKph: 0,
            accuracyMeters: 8,
          ),
        )
        .toList(growable: false);
  }

  @override
  Stream<List<VehiclePosition>> watchPositions() async* {
    yield await getLatestPositions();
  }
}
