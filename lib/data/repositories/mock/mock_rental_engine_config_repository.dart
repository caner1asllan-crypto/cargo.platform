import '../../mock/mock_backend_state.dart';
import '../../models/rental_engine.dart';
import '../rental_engine_config_repository.dart';

class MockRentalEngineConfigRepository implements RentalEngineConfigRepository {
  const MockRentalEngineConfigRepository({required this.backend});

  final MockBackendState backend;

  @override
  Future<RentalEngineConfig> getConfig() async => backend.rentalEngineConfig;
}
