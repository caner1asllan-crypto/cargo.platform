enum VehicleAvailabilityStatus {
  available,
  reserved,
  inUse,
  maintenance,
  businessBlock,
  offline,
  offlineReservation,
}

class VehicleAvailabilityWindow {
  const VehicleAvailabilityWindow({
    required this.id,
    required this.vehicleId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.reason,
    this.businessManaged = false,
  });

  final String id;
  final String vehicleId;
  final DateTime startAt;
  final DateTime endAt;
  final VehicleAvailabilityStatus status;
  final String? reason;
  final bool businessManaged;

  bool overlaps(DateTime otherStart, DateTime otherEnd) =>
      startAt.isBefore(otherEnd) && otherStart.isBefore(endAt);

  bool contains(DateTime instant) =>
      !instant.isBefore(startAt) && instant.isBefore(endAt);

  bool get blocksBooking => status != VehicleAvailabilityStatus.available;
}

class AvailabilityBlockDraft {
  const AvailabilityBlockDraft({
    required this.vehicleId,
    required this.startAt,
    required this.endAt,
    required this.status,
    this.reason,
  }) : assert(status != VehicleAvailabilityStatus.available),
       assert(status != VehicleAvailabilityStatus.reserved),
       assert(status != VehicleAvailabilityStatus.inUse);

  final String vehicleId;
  final DateTime startAt;
  final DateTime endAt;
  final VehicleAvailabilityStatus status;
  final String? reason;
}
