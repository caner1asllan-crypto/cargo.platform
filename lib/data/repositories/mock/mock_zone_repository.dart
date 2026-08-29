import '../../mock/mock_backend_state.dart';
import '../../mock/mock_rental_engine_data.dart';
import '../../models/cargo_zone.dart';
import '../../models/geo_point.dart';
import '../../services/cargo_zone_service.dart';
import '../zone_repository.dart';

class MockZoneRepository implements ZoneRepository {
  const MockZoneRepository({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<CargoZone>> getActiveZones({String? cityId}) async {
    await _wait();
    return List<CargoZone>.unmodifiable(
      MockRentalEngineData.zones.where(
        (zone) => zone.active && (cityId == null || zone.cityId == cityId),
      ),
    );
  }

  @override
  Future<DropoffEligibility> evaluateDropoff({
    required GeoPoint location,
    required DateTime at,
    String? providerId,
  }) async {
    final zones = await getActiveZones();
    final eligible = zones
        .where(
          (zone) =>
              zone.dropoffAllowed &&
              zone.allowsProvider(providerId) &&
              zone.isOpenAt(at),
        )
        .toList(growable: false);
    CargoZone? containing;
    CargoZone? nearest;
    var nearestDistance = double.infinity;
    for (final zone in eligible) {
      final distance = CargoZoneGeometry.distanceToZoneMeters(zone, location);
      if (distance == 0 && containing == null) containing = zone;
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearest = zone;
      }
    }
    return DropoffEligibility(
      allowed: containing != null,
      zone: containing,
      nearestZone: nearest,
      distanceToNearestZoneMeters: containing == null ? nearestDistance : 0,
      reasonCode: containing == null ? 'outside_dropoff_zone' : null,
    );
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
