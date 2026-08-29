import '../models/cargo_zone.dart';
import '../models/geo_point.dart';
import '../models/vehicle_damage.dart';

abstract final class MockRentalEngineData {
  static final List<VehicleDamage> damages = List<VehicleDamage>.unmodifiable(
    <VehicleDamage>[
      VehicleDamage(
        id: 'damage-clio-rear-bumper',
        vehicleId: 'clio-white',
        area: VehicleDamageArea.rearBumper,
        description: 'Sağ arka tamponda yüzeysel çizik',
        photoPaths: const <String>['assets/vehicles/demo_clio/rear.png'],
        recordedAt: DateTime.utc(2026, 7, 28, 14, 20),
      ),
      VehicleDamage(
        id: 'damage-clio-left-wheel',
        vehicleId: 'clio-white',
        area: VehicleDamageArea.leftFrontWheel,
        description: 'Sol ön jantta hafif sürtme izi',
        photoPaths: const <String>['assets/vehicles/demo_clio/left.png'],
        recordedAt: DateTime.utc(2026, 8, 3, 11, 10),
      ),
      VehicleDamage(
        id: 'damage-clio-front-bumper',
        vehicleId: 'clio-white',
        area: VehicleDamageArea.frontBumper,
        description: 'Ön tamponda küçük taş izi',
        photoPaths: const <String>['assets/vehicles/demo_clio/front.png'],
        recordedAt: DateTime.utc(2026, 8, 9, 9, 45),
      ),
    ],
  );

  static final List<CargoZone> zones = List<CargoZone>.unmodifiable(<CargoZone>[
    _zone(
      id: 'van-airport',
      name: 'Van Ferit Melen Havalimanı',
      south: 38.457,
      west: 43.318,
      north: 38.476,
      east: 43.346,
    ),
    _zone(
      id: 'ipekyolu',
      name: 'İpekyolu',
      south: 38.482,
      west: 43.36,
      north: 38.516,
      east: 43.407,
    ),
    _zone(
      id: 'besyol',
      name: 'Beşyol',
      south: 38.492,
      west: 43.372,
      north: 38.507,
      east: 43.391,
    ),
    _zone(
      id: 'maras-caddesi',
      name: 'Maraş Caddesi',
      south: 38.485,
      west: 43.376,
      north: 38.5,
      east: 43.394,
    ),
    _zone(
      id: 'van-avm',
      name: 'Van AVM',
      south: 38.484,
      west: 43.38,
      north: 38.497,
      east: 43.397,
    ),
    _zone(
      id: 'yyu-tusba',
      name: 'YYÜ / Tuşba',
      south: 38.552,
      west: 43.267,
      north: 38.589,
      east: 43.306,
    ),
    _zone(
      id: 'iskele',
      name: 'İskele',
      south: 38.5,
      west: 43.298,
      north: 38.53,
      east: 43.336,
    ),
    _zone(
      id: 'edremit',
      name: 'Edremit',
      south: 38.403,
      west: 43.236,
      north: 38.438,
      east: 43.278,
    ),
    _zone(
      id: 'edremit-sahil',
      name: 'Edremit Sahil',
      south: 38.396,
      west: 43.218,
      north: 38.424,
      east: 43.249,
    ),
  ]);

  static CargoZone _zone({
    required String id,
    required String name,
    required double south,
    required double west,
    required double north,
    required double east,
  }) => CargoZone(
    id: id,
    cityId: 'van',
    name: name,
    polygon: <GeoPoint>[
      GeoPoint(latitude: south, longitude: west),
      GeoPoint(latitude: south, longitude: east),
      GeoPoint(latitude: north, longitude: east),
      GeoPoint(latitude: north, longitude: west),
    ],
  );
}
