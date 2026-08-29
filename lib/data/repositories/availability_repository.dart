import '../models/vehicle_availability.dart';

abstract interface class AvailabilityRepository {
  Future<List<VehicleAvailabilityWindow>> getAvailability(
    String vehicleId, {
    required DateTime from,
    required DateTime to,
  });

  Future<bool> isAvailable(
    String vehicleId, {
    required DateTime startAt,
    required DateTime endAt,
  });

  Future<VehicleAvailabilityWindow> addBusinessBlock(
    AvailabilityBlockDraft draft,
  );

  Future<void> removeBusinessBlock(String blockId);
}
