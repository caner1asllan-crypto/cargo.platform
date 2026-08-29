import '../models/enums.dart';

class VehicleConnectivityResult {
  const VehicleConnectivityResult({
    required this.vehicleId,
    required this.status,
    required this.providerId,
    this.message,
  });

  final String vehicleId;
  final VehicleConnectivityStatus status;
  final String providerId;
  final String? message;

  bool get isConnected => status == VehicleConnectivityStatus.connected;
}

/// Replaceable connectivity boundary for a future Keyless/OEM provider.
abstract interface class VehicleConnectivityProvider {
  String get providerId;
  Set<VehicleConnectivityCapability> get capabilities;
  Future<VehicleConnectivityResult> connect(String vehicleId);
  Future<void> disconnect(String vehicleId);
}
