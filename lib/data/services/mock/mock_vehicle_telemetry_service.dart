import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../vehicle_telemetry_service.dart';

class MockVehicleTelemetryService implements VehicleTelemetryService {
  const MockVehicleTelemetryService({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<VehicleTelemetrySnapshot> getLatestTelemetry(String vehicleId) async {
    await Future<void>.delayed(latency);
    for (final vehicle in MockData.vehicles) {
      if (vehicle.id != vehicleId) continue;
      return VehicleTelemetrySnapshot(
        vehicleId: vehicle.id,
        providerId: vehicle.gpsProviderId ?? 'mock-telemetry',
        recordedAt: backend.now(),
        fuelLevel: vehicle.fuelLevel,
        estimatedRangeKm: vehicle.estimatedRange,
        mileageKm: vehicle.mileage,
      );
    }
    throw const DataException(
      'Araç telemetri verisi bulunamadı.',
      code: 'telemetry_not_found',
    );
  }
}
