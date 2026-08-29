import '../models/rental_engine.dart';

abstract interface class RentalEngineConfigRepository {
  Future<RentalEngineConfig> getConfig();
}
