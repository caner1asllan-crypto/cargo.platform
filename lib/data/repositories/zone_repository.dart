import '../models/cargo_zone.dart';
import '../models/geo_point.dart';

abstract interface class ZoneRepository {
  Future<List<CargoZone>> getActiveZones({String? cityId});

  Future<DropoffEligibility> evaluateDropoff({
    required GeoPoint location,
    required DateTime at,
    String? providerId,
  });
}
