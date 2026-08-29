import 'package:cargo_mobile/data/data.dart';

/// SDK-independent geographic bounds used by the map search and its tests.
class MapSearchBounds {
  const MapSearchBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  bool containsCoordinates({
    required double latitude,
    required double longitude,
  }) {
    final insideLatitude = latitude >= south && latitude <= north;
    final insideLongitude = west <= east
        ? longitude >= west && longitude <= east
        : longitude >= west || longitude <= east;
    return insideLatitude && insideLongitude;
  }

  bool containsVehicle(Vehicle vehicle) => containsCoordinates(
    latitude: vehicle.latitude,
    longitude: vehicle.longitude,
  );
}

List<Vehicle> vehiclesInsideBounds(
  Iterable<Vehicle> vehicles,
  MapSearchBounds? bounds,
) {
  if (bounds == null) return List<Vehicle>.unmodifiable(vehicles);
  return List<Vehicle>.unmodifiable(vehicles.where(bounds.containsVehicle));
}

/// Controlled demo operating boundary covering central Van, Tuşba and Edremit.
/// Coordinates are kept outside the widget so a production GeoJSON can replace
/// them without touching map presentation code.
const List<GeoPoint> vanServiceAreaBoundary = <GeoPoint>[
  GeoPoint(latitude: 38.385, longitude: 43.205),
  GeoPoint(latitude: 38.365, longitude: 43.270),
  GeoPoint(latitude: 38.375, longitude: 43.370),
  GeoPoint(latitude: 38.410, longitude: 43.465),
  GeoPoint(latitude: 38.480, longitude: 43.490),
  GeoPoint(latitude: 38.555, longitude: 43.470),
  GeoPoint(latitude: 38.600, longitude: 43.400),
  GeoPoint(latitude: 38.610, longitude: 43.275),
  GeoPoint(latitude: 38.550, longitude: 43.195),
  GeoPoint(latitude: 38.385, longitude: 43.205),
];

Map<String, Object> vanServiceAreaGeoJson() => <String, Object>{
  'type': 'Feature',
  'properties': <String, Object>{'name': 'CarGo Van hizmet alanı'},
  'geometry': <String, Object>{
    'type': 'Polygon',
    'coordinates': <Object>[
      vanServiceAreaBoundary
          .map((point) => <double>[point.longitude, point.latitude])
          .toList(growable: false),
    ],
  },
};

/// Ray-casting containment check used to keep demo vehicles and the rendered
/// service polygon consistent. Boundary points are treated as inside.
bool isInsideVanServiceArea({
  required double latitude,
  required double longitude,
}) {
  var inside = false;
  for (
    var index = 0, previous = vanServiceAreaBoundary.length - 1;
    index < vanServiceAreaBoundary.length;
    previous = index++
  ) {
    final currentPoint = vanServiceAreaBoundary[index];
    final previousPoint = vanServiceAreaBoundary[previous];

    if (_isPointOnSegment(
      latitude: latitude,
      longitude: longitude,
      first: previousPoint,
      second: currentPoint,
    )) {
      return true;
    }

    final crossesLatitude =
        (currentPoint.latitude > latitude) !=
        (previousPoint.latitude > latitude);
    if (!crossesLatitude) continue;

    final intersectionLongitude =
        (previousPoint.longitude - currentPoint.longitude) *
            (latitude - currentPoint.latitude) /
            (previousPoint.latitude - currentPoint.latitude) +
        currentPoint.longitude;
    if (longitude < intersectionLongitude) inside = !inside;
  }
  return inside;
}

bool _isPointOnSegment({
  required double latitude,
  required double longitude,
  required GeoPoint first,
  required GeoPoint second,
}) {
  const tolerance = 0.0000001;
  final cross =
      (longitude - first.longitude) * (second.latitude - first.latitude) -
      (latitude - first.latitude) * (second.longitude - first.longitude);
  if (cross.abs() > tolerance) return false;

  return longitude >=
          (first.longitude < second.longitude
                  ? first.longitude
                  : second.longitude) -
              tolerance &&
      longitude <=
          (first.longitude > second.longitude
                  ? first.longitude
                  : second.longitude) +
              tolerance &&
      latitude >=
          (first.latitude < second.latitude
                  ? first.latitude
                  : second.latitude) -
              tolerance &&
      latitude <=
          (first.latitude > second.latitude
                  ? first.latitude
                  : second.latitude) +
              tolerance;
}
