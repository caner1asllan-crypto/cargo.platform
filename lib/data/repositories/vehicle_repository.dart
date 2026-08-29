import '../models/vehicle.dart';

abstract interface class VehicleRepository {
  Future<List<Vehicle>> getVehicles({
    VehicleFilter filter = const VehicleFilter(),
  });

  Future<Vehicle?> getVehicleById(String vehicleId);

  Future<List<Vehicle>> getFavoriteVehicles();

  Future<bool> toggleFavorite(String vehicleId);
}
