import '../models/vehicle_damage.dart';

abstract interface class DamageRepository {
  Future<List<VehicleDamage>> getVehicleDamages(String vehicleId);
  Future<List<DamageReport>> getDamageReports({String? vehicleId});
  Future<DamageReport> reportDamage(DamageReportDraft draft);
}
