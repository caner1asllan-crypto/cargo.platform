import '../models/geo_point.dart';

class VehiclePosition {
  const VehiclePosition({
    required this.vehicleId,
    required this.position,
    required this.recordedAt,
    this.heading,
    this.speedKph,
    this.accuracyMeters,
  });

  final String vehicleId;
  final GeoPoint position;
  final DateTime recordedAt;
  final double? heading;
  final double? speedKph;
  final double? accuracyMeters;
}

/// Boundary for a future Arvento, generic GPS or telematics implementation.
abstract interface class VehicleLocationService {
  Future<List<VehiclePosition>> getLatestPositions();
  Stream<List<VehiclePosition>> watchPositions();
}
