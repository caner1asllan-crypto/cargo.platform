import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_backend_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockBackendState backend;
  late MockVehicleRepository repository;

  setUp(() {
    backend = MockBackendState();
    repository = MockVehicleRepository(backend: backend);
  });

  tearDown(() => backend.dispose());

  test('returns 15 complete vehicles distributed around Van', () async {
    final vehicles = await repository.getVehicles();

    expect(vehicles, hasLength(15));
    expect(vehicles.map((vehicle) => vehicle.id).toSet(), hasLength(15));
    expect(vehicles.map((vehicle) => vehicle.position).toSet(), hasLength(15));
    expect(
      vehicles.every(
        (vehicle) =>
            vehicle.latitude >= 38.40 &&
            vehicle.latitude <= 38.58 &&
            vehicle.longitude >= 43.23 &&
            vehicle.longitude <= 43.44,
      ),
      isTrue,
    );
    expect(
      vehicles.every(
        (vehicle) => vehicle.imageGallery.orderedImages.length >= 6,
      ),
      isTrue,
    );
    expect(vehicles.every((vehicle) => vehicle.providerId.isNotEmpty), isTrue);
    expect(
      vehicles.every((vehicle) => vehicle.plate.startsWith('65 CG')),
      isTrue,
    );
  });

  test('applies production-style vehicle filters', () async {
    final vehicles = await repository.getVehicles(
      filter: const VehicleFilter(
        transmissions: <Transmission>{Transmission.manual},
        fuelTypes: <FuelType>{FuelType.diesel},
      ),
    );

    expect(vehicles, hasLength(1));
    expect(vehicles.single.id, 'egea-grey');
  });

  test(
    'demo status override hides unavailable vehicle from default query',
    () async {
      backend.applyDemoSettings(
        const DemoSettings(
          vehicleStatusOverrides: <String, VehicleStatus>{
            'clio-white': VehicleStatus.maintenance,
          },
        ),
      );

      final vehicles = await repository.getVehicles();

      expect(vehicles, hasLength(14));
      expect(vehicles.any((vehicle) => vehicle.id == 'clio-white'), isFalse);
    },
  );
}
