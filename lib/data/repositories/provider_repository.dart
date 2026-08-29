import '../models/vehicle_provider.dart';

abstract interface class ProviderRepository {
  Future<List<VehicleProviderCompany>> getProviders();
  Future<VehicleProviderCompany?> getProviderById(String providerId);
}
