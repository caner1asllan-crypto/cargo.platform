import 'dart:math' as math;

import '../models/cargo_zone.dart';
import '../models/geo_point.dart';

abstract final class CargoZoneGeometry {
  static bool contains(CargoZone zone, GeoPoint point) {
    final polygon = zone.polygon;
    var inside = false;
    for (
      var current = 0, previous = polygon.length - 1;
      current < polygon.length;
      previous = current++
    ) {
      final a = polygon[previous];
      final b = polygon[current];
      if (_isOnSegment(point, a, b)) return true;

      final intersects =
          (a.latitude > point.latitude) != (b.latitude > point.latitude) &&
          point.longitude <
              (b.longitude - a.longitude) *
                      (point.latitude - a.latitude) /
                      (b.latitude - a.latitude) +
                  a.longitude;
      if (intersects) inside = !inside;
    }
    return inside;
  }

  static double distanceMeters(GeoPoint first, GeoPoint second) {
    const earthRadiusMeters = 6371000.0;
    final firstLatitude = _radians(first.latitude);
    final secondLatitude = _radians(second.latitude);
    final latitudeDelta = secondLatitude - firstLatitude;
    final longitudeDelta = _radians(second.longitude - first.longitude);
    final haversine =
        math.pow(math.sin(latitudeDelta / 2), 2) +
        math.cos(firstLatitude) *
            math.cos(secondLatitude) *
            math.pow(math.sin(longitudeDelta / 2), 2);
    return 2 *
        earthRadiusMeters *
        math.asin(math.min(1, math.sqrt(haversine.toDouble())));
  }

  static double distanceToZoneMeters(CargoZone zone, GeoPoint point) {
    if (contains(zone, point)) return 0;
    var closest = double.infinity;
    for (final vertex in zone.polygon) {
      closest = math.min(closest, distanceMeters(vertex, point));
    }
    return closest;
  }

  static bool _isOnSegment(GeoPoint point, GeoPoint a, GeoPoint b) {
    const epsilon = 1e-10;
    final cross =
        (point.latitude - a.latitude) * (b.longitude - a.longitude) -
        (point.longitude - a.longitude) * (b.latitude - a.latitude);
    if (cross.abs() > epsilon) return false;
    final minimumLatitude = math.min(a.latitude, b.latitude) - epsilon;
    final maximumLatitude = math.max(a.latitude, b.latitude) + epsilon;
    final minimumLongitude = math.min(a.longitude, b.longitude) - epsilon;
    final maximumLongitude = math.max(a.longitude, b.longitude) + epsilon;
    return point.latitude >= minimumLatitude &&
        point.latitude <= maximumLatitude &&
        point.longitude >= minimumLongitude &&
        point.longitude <= maximumLongitude;
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
