enum VehicleDamageArea {
  frontBumper,
  rearBumper,
  leftFrontWheel,
  rightFrontWheel,
  leftRearWheel,
  rightRearWheel,
  leftSide,
  rightSide,
  windshield,
  roof,
  interior,
  other,
}

enum VehicleDamageStatus { known, underReview, resolved }

enum DamageReportPhase { pickup, activeRental, returnInspection }

class VehicleDamage {
  const VehicleDamage({
    required this.id,
    required this.vehicleId,
    required this.area,
    required this.description,
    required this.photoPaths,
    required this.recordedAt,
    this.status = VehicleDamageStatus.known,
  }) : assert(photoPaths.length > 0);

  final String id;
  final String vehicleId;
  final VehicleDamageArea area;
  final String description;
  final List<String> photoPaths;
  final DateTime recordedAt;
  final VehicleDamageStatus status;
}

class DamageReportDraft {
  const DamageReportDraft({
    required this.vehicleId,
    required this.area,
    required this.description,
    required this.photoPaths,
    required this.observedAt,
    required this.phase,
    this.bookingId,
    this.rentalId,
  }) : assert(photoPaths.length > 0),
       assert(bookingId != null || rentalId != null);

  final String vehicleId;
  final String? bookingId;
  final String? rentalId;
  final VehicleDamageArea area;
  final String description;
  final List<String> photoPaths;
  final DateTime observedAt;
  final DamageReportPhase phase;
}

class DamageReport {
  const DamageReport({
    required this.id,
    required this.vehicleId,
    required this.area,
    required this.description,
    required this.photoPaths,
    required this.observedAt,
    required this.phase,
    required this.status,
    this.bookingId,
    this.rentalId,
  });

  final String id;
  final String vehicleId;
  final String? bookingId;
  final String? rentalId;
  final VehicleDamageArea area;
  final String description;
  final List<String> photoPaths;
  final DateTime observedAt;
  final DamageReportPhase phase;
  final VehicleDamageStatus status;
}
