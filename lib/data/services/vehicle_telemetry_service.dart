class VehicleTelemetrySnapshot {
  const VehicleTelemetrySnapshot({
    required this.vehicleId,
    required this.providerId,
    required this.recordedAt,
    this.fuelLevel,
    this.estimatedRangeKm,
    this.mileageKm,
    this.batteryLevel,
  });

  final String vehicleId;
  final String providerId;
  final DateTime recordedAt;
  final int? fuelLevel;
  final int? estimatedRangeKm;
  final int? mileageKm;
  final int? batteryLevel;
}

/// Provider-independent boundary for Arvento, Mobiliz, Geotab, OEM or generic
/// telematics adapters. Widgets must never call a provider SDK directly.
abstract interface class VehicleTelemetryService {
  Future<VehicleTelemetrySnapshot> getLatestTelemetry(String vehicleId);
}
