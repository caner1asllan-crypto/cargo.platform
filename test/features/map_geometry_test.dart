import 'package:cargo_mobile/data/mock/mock_data.dart';
import 'package:cargo_mobile/features/map/map_geometry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Van service area contains all 15 available demo vehicles', () {
    final outside = MockData.vehicles
        .where(
          (vehicle) => !isInsideVanServiceArea(
            latitude: vehicle.latitude,
            longitude: vehicle.longitude,
          ),
        )
        .map((vehicle) => vehicle.id)
        .toList();

    expect(outside, isEmpty);
  });

  test('map bounds filter both markers and nearby sheet data', () {
    const centralVan = MapSearchBounds(
      south: 38.48,
      west: 43.37,
      north: 38.51,
      east: 43.40,
    );

    final visible = vehiclesInsideBounds(MockData.vehicles, centralVan);

    expect(visible, isNotEmpty);
    expect(visible.length, lessThan(MockData.vehicles.length));
    expect(visible.every(centralVan.containsVehicle), isTrue);
    expect(visible.any((vehicle) => vehicle.id == 'clio-grey'), isTrue);
    expect(visible.any((vehicle) => vehicle.id == 'corsa-white'), isFalse);
  });
}
