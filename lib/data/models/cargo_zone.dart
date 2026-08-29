import 'geo_point.dart';

class ZoneOperatingWindow {
  const ZoneOperatingWindow({
    required this.startMinute,
    required this.endMinute,
  }) : assert(startMinute >= 0 && startMinute < 1440),
       assert(endMinute > 0 && endMinute <= 1440),
       assert(endMinute > startMinute);

  final int startMinute;
  final int endMinute;

  bool contains(DateTime localTime) {
    final minute = localTime.hour * 60 + localTime.minute;
    return minute >= startMinute && minute < endMinute;
  }
}

class CargoZone {
  const CargoZone({
    required this.id,
    required this.cityId,
    required this.name,
    required this.polygon,
    this.pickupAllowed = true,
    this.dropoffAllowed = true,
    this.capacity,
    this.active = true,
    this.operatingHours = const <int, List<ZoneOperatingWindow>>{},
    this.extraFee = 0,
    this.providerRestrictions = const <String>{},
  }) : assert(polygon.length >= 3),
       assert(capacity == null || capacity >= 0),
       assert(extraFee >= 0);

  final String id;
  final String cityId;
  final String name;
  final List<GeoPoint> polygon;
  final bool pickupAllowed;
  final bool dropoffAllowed;
  final int? capacity;
  final bool active;

  /// ISO weekday (1 Monday ... 7 Sunday) to local operating windows.
  final Map<int, List<ZoneOperatingWindow>> operatingHours;
  final int extraFee;
  final Set<String> providerRestrictions;

  bool allowsProvider(String? providerId) =>
      providerRestrictions.isEmpty ||
      (providerId != null && providerRestrictions.contains(providerId));

  bool isOpenAt(DateTime localTime) {
    if (!active) return false;
    final windows = operatingHours[localTime.weekday];
    if (windows == null || windows.isEmpty) return true;
    return windows.any((window) => window.contains(localTime));
  }
}

class DropoffEligibility {
  const DropoffEligibility({
    required this.allowed,
    required this.distanceToNearestZoneMeters,
    this.zone,
    this.nearestZone,
    this.reasonCode,
  });

  final bool allowed;
  final CargoZone? zone;
  final CargoZone? nearestZone;
  final double distanceToNearestZoneMeters;
  final String? reasonCode;
}
