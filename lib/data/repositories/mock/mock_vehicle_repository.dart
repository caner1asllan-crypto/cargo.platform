import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/vehicle.dart';
import '../vehicle_repository.dart';

class MockVehicleRepository implements VehicleRepository {
  MockVehicleRepository({required this.backend, this.latency = Duration.zero});

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<Vehicle>> getVehicles({
    VehicleFilter filter = const VehicleFilter(),
  }) async {
    await _wait();
    return MockData.vehicles
        .map(_withStatusOverride)
        .where(filter.matches)
        .toList(growable: false);
  }

  @override
  Future<Vehicle?> getVehicleById(String vehicleId) async {
    await _wait();
    for (final vehicle in MockData.vehicles) {
      if (vehicle.id == vehicleId) return _withStatusOverride(vehicle);
    }
    return null;
  }

  @override
  Future<List<Vehicle>> getFavoriteVehicles() async {
    await _wait();
    final favoriteIds =
        backend.currentUser?.favoriteVehicleIds ?? const <String>{};
    return MockData.vehicles
        .where((Vehicle vehicle) => favoriteIds.contains(vehicle.id))
        .map(_withStatusOverride)
        .toList(growable: false);
  }

  @override
  Future<bool> toggleFavorite(String vehicleId) async {
    await _wait();
    if (!MockData.vehicles.any((Vehicle vehicle) => vehicle.id == vehicleId)) {
      throw const DataException('Araç bulunamadı.', code: 'vehicle_not_found');
    }
    final favorites = Set<String>.of(
      backend.currentUser?.favoriteVehicleIds ?? const <String>{},
    );
    final isFavorite = favorites.contains(vehicleId);
    if (isFavorite) {
      favorites.remove(vehicleId);
    } else {
      favorites.add(vehicleId);
    }
    backend.updateFavorites(favorites);
    return !isFavorite;
  }

  Vehicle _withStatusOverride(Vehicle vehicle) => vehicle.copyWith(
    status: backend.vehicleStatus(vehicle.id, vehicle.status),
  );

  Future<void> _wait() => Future<void>.delayed(latency);
}
