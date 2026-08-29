import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('default map provider resolves all 15 vehicles', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.listen(mapVehiclesProvider, (_, _) {});

    final vehicles = await container.read(vehiclesProvider.future);
    await container.read(vehiclePositionsProvider.future);

    expect(vehicles, hasLength(15));
    expect(container.read(mapVehiclesProvider).requireValue, hasLength(15));
  });

  test('map vehicles merge location service positions by vehicle id', () async {
    final vehicle = MockData.vehicles.first;
    final movedPosition = VehiclePosition(
      vehicleId: vehicle.id,
      position: const GeoPoint(latitude: 38.55, longitude: 43.44),
      recordedAt: DateTime(2026),
    );
    final container = ProviderContainer(
      overrides: [
        vehiclesProvider.overrideWith((ref) async => <Vehicle>[vehicle]),
        vehiclePositionsProvider.overrideWith(
          (ref) => Stream.value(<VehiclePosition>[movedPosition]),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(vehiclesProvider.future);
    await container.read(vehiclePositionsProvider.future);
    final mapVehicles = container.read(mapVehiclesProvider).requireValue;

    expect(mapVehicles.single.latitude, 38.55);
    expect(mapVehicles.single.longitude, 43.44);
  });
}
