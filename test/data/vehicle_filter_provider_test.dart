import 'package:cargo_mobile/data/data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'map filter state refreshes the repository-backed vehicle list',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(await container.read(vehiclesProvider.future), hasLength(15));

      container
          .read(vehicleFilterProvider.notifier)
          .state = const VehicleFilter(
        transmissions: <Transmission>{Transmission.manual},
      );

      final filtered = await container.read(vehiclesProvider.future);
      expect(filtered, isNotEmpty);
      expect(
        filtered,
        everyElement(
          isA<Vehicle>().having(
            (vehicle) => vehicle.transmission,
            'transmission',
            Transmission.manual,
          ),
        ),
      );
    },
  );
}
