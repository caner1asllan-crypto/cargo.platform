import '../../models/directions.dart';
import '../../models/geo_point.dart';
import '../cargo_zone_service.dart';
import '../directions_provider.dart';

class MockDirectionsProvider implements DirectionsProvider {
  const MockDirectionsProvider({this.latency = Duration.zero});

  final Duration latency;

  @override
  Future<DirectionsRoute> getRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    DirectionsTravelMode travelMode = DirectionsTravelMode.walking,
  }) async {
    await Future<void>.delayed(latency);
    final directDistance = CargoZoneGeometry.distanceMeters(
      origin,
      destination,
    );
    final routeDistance = directDistance * 1.18;
    final metersPerSecond = switch (travelMode) {
      DirectionsTravelMode.walking => 1.3,
      DirectionsTravelMode.driving => 8.3,
    };
    return DirectionsRoute(
      origin: origin,
      destination: destination,
      distanceMeters: routeDistance,
      estimatedDuration: Duration(
        seconds: (routeDistance / metersPerSecond).ceil(),
      ),
      geometry: <GeoPoint>[origin, destination],
      providerId: 'mock-directions',
      travelMode: travelMode,
    );
  }

  @override
  Future<bool> openExternalDirections({
    required GeoPoint destination,
    String? label,
  }) async {
    await Future<void>.delayed(latency);
    return true;
  }
}
