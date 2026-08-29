import '../../mock/mock_backend_state.dart';
import '../../models/enums.dart';
import '../vehicle_connectivity_provider.dart';

class MockVehicleConnectivityProvider implements VehicleConnectivityProvider {
  MockVehicleConnectivityProvider({
    required this.backend,
    this.latency = const Duration(milliseconds: 250),
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  String get providerId => 'mock-keyless';

  @override
  Set<VehicleConnectivityCapability> get capabilities => const {
    VehicleConnectivityCapability.location,
    VehicleConnectivityCapability.lock,
    VehicleConnectivityCapability.unlock,
    VehicleConnectivityCapability.telemetry,
  };

  @override
  Future<VehicleConnectivityResult> connect(String vehicleId) async {
    await Future<void>.delayed(latency);
    final succeeds = backend.settings.unlockSucceeds;
    return VehicleConnectivityResult(
      vehicleId: vehicleId,
      status: succeeds
          ? VehicleConnectivityStatus.connected
          : VehicleConnectivityStatus.failed,
      providerId: providerId,
      message: succeeds ? null : 'Demo bağlantı hatası.',
    );
  }

  @override
  Future<void> disconnect(String vehicleId) async {
    await Future<void>.delayed(latency);
  }
}
