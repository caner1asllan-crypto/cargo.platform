import '../../mock/mock_data.dart';
import '../../models/vehicle_provider.dart';
import '../provider_repository.dart';

class MockProviderRepository implements ProviderRepository {
  const MockProviderRepository();

  @override
  Future<List<VehicleProviderCompany>> getProviders() async =>
      MockData.providers;

  @override
  Future<VehicleProviderCompany?> getProviderById(String providerId) async {
    for (final provider in MockData.providers) {
      if (provider.id == providerId) return provider;
    }
    return null;
  }
}
