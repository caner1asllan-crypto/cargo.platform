import '../models/directions.dart';
import '../models/geo_point.dart';

abstract interface class DirectionsProvider {
  Future<DirectionsRoute> getRoute({
    required GeoPoint origin,
    required GeoPoint destination,
    DirectionsTravelMode travelMode = DirectionsTravelMode.walking,
  });

  Future<bool> openExternalDirections({
    required GeoPoint destination,
    String? label,
  });
}
