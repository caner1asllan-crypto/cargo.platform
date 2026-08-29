import 'geo_point.dart';

enum DirectionsTravelMode { walking, driving }

class DirectionsRoute {
  const DirectionsRoute({
    required this.origin,
    required this.destination,
    required this.distanceMeters,
    required this.estimatedDuration,
    required this.geometry,
    required this.providerId,
    required this.travelMode,
  }) : assert(distanceMeters >= 0);

  final GeoPoint origin;
  final GeoPoint destination;
  final double distanceMeters;
  final Duration estimatedDuration;
  final List<GeoPoint> geometry;
  final String providerId;
  final DirectionsTravelMode travelMode;
}
