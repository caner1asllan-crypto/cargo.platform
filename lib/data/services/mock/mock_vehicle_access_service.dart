import 'dart:async';

import '../../data_exception.dart';
import '../../models/enums.dart';
import '../vehicle_access_service.dart';
import '../vehicle_connectivity_provider.dart';

class MockVehicleAccessService implements VehicleAccessService {
  MockVehicleAccessService({
    required this.connectivityProvider,
    this.commandLatency = const Duration(milliseconds: 250),
  });

  final VehicleConnectivityProvider connectivityProvider;
  final Duration commandLatency;
  final Map<String, VehicleAccessState> _states =
      <String, VehicleAccessState>{};
  final Map<String, StreamController<VehicleAccessState>> _controllers =
      <String, StreamController<VehicleAccessState>>{};

  @override
  VehicleAccessState getAccessState(String vehicleId) =>
      _states[vehicleId] ?? VehicleAccessState.locked;

  @override
  Stream<VehicleAccessState> watchAccessState(String vehicleId) async* {
    yield getAccessState(vehicleId);
    yield* _controller(vehicleId).stream;
  }

  @override
  Future<void> unlockVehicle(String vehicleId) async {
    _setState(vehicleId, VehicleAccessState.connecting);
    final result = await connectivityProvider.connect(vehicleId);
    if (!result.isConnected) {
      _setState(vehicleId, VehicleAccessState.failed);
      throw VehicleAccessException(
        result.message ?? 'Araçla bağlantı kurulamadı.',
      );
    }
    await Future<void>.delayed(commandLatency);
    _setState(vehicleId, VehicleAccessState.unlocked);
  }

  @override
  Future<void> lockVehicle(String vehicleId) async {
    _setState(vehicleId, VehicleAccessState.locking);
    final result = await connectivityProvider.connect(vehicleId);
    if (!result.isConnected) {
      _setState(vehicleId, VehicleAccessState.failed);
      throw VehicleAccessException(result.message ?? 'Araç kilitlenemedi.');
    }
    await Future<void>.delayed(commandLatency);
    _setState(vehicleId, VehicleAccessState.locked);
    await connectivityProvider.disconnect(vehicleId);
  }

  StreamController<VehicleAccessState> _controller(String vehicleId) =>
      _controllers.putIfAbsent(
        vehicleId,
        () => StreamController<VehicleAccessState>.broadcast(sync: true),
      );

  void _setState(String vehicleId, VehicleAccessState state) {
    _states[vehicleId] = state;
    _controller(vehicleId).add(state);
  }

  Future<void> dispose() async {
    await Future.wait(
      _controllers.values.map(
        (StreamController<VehicleAccessState> controller) => controller.close(),
      ),
    );
  }
}
