import '../models/enums.dart';

/// The UI depends on this boundary, never on a telematics SDK directly.
abstract interface class VehicleAccessService {
  Stream<VehicleAccessState> watchAccessState(String vehicleId);
  VehicleAccessState getAccessState(String vehicleId);
  Future<void> unlockVehicle(String vehicleId);
  Future<void> lockVehicle(String vehicleId);
}
