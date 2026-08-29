import 'enums.dart';

class Rental {
  const Rental({
    required this.id,
    required this.bookingId,
    required this.userId,
    required this.vehicleId,
    required this.status,
    required this.startAt,
    required this.scheduledEndAt,
    required this.usagePrice,
    this.startedAt,
    this.completedAt,
    this.pickupZoneId,
    this.dropoffZoneId,
    this.extensionCount = 0,
  }) : assert(extensionCount >= 0);

  final String id;
  final String bookingId;
  final String userId;
  final String vehicleId;
  final RentalStatus status;

  /// Reserved start retained for compatibility with V1 screens.
  final DateTime startAt;

  /// Actual billable start assigned by the backend on activation.
  final DateTime? startedAt;
  final DateTime scheduledEndAt;
  final int usagePrice;
  final DateTime? completedAt;
  final String? pickupZoneId;
  final String? dropoffZoneId;
  final int extensionCount;

  DateTime get billingStartedAt => startedAt ?? startAt;

  Rental copyWith({
    RentalStatus? status,
    DateTime? startedAt,
    DateTime? scheduledEndAt,
    int? usagePrice,
    DateTime? completedAt,
    String? pickupZoneId,
    String? dropoffZoneId,
    int? extensionCount,
  }) => Rental(
    id: id,
    bookingId: bookingId,
    userId: userId,
    vehicleId: vehicleId,
    status: status ?? this.status,
    startAt: startAt,
    startedAt: startedAt ?? this.startedAt,
    scheduledEndAt: scheduledEndAt ?? this.scheduledEndAt,
    usagePrice: usagePrice ?? this.usagePrice,
    completedAt: completedAt ?? this.completedAt,
    pickupZoneId: pickupZoneId ?? this.pickupZoneId,
    dropoffZoneId: dropoffZoneId ?? this.dropoffZoneId,
    extensionCount: extensionCount ?? this.extensionCount,
  );
}

class RentalExtension {
  const RentalExtension({
    required this.id,
    required this.rentalId,
    required this.previousEndAt,
    required this.newEndAt,
    required this.additionalPrice,
    required this.createdAt,
  });

  final String id;
  final String rentalId;
  final DateTime previousEndAt;
  final DateTime newEndAt;
  final int additionalPrice;
  final DateTime createdAt;

  Duration get duration => newEndAt.difference(previousEndAt);
}

class RentalCompletionChecklist {
  const RentalCompletionChecklist({
    required this.parkedInAllowedArea,
    required this.personalBelongingsRemoved,
    required this.keyLeftInside,
    required this.windowsClosed,
    required this.hasNewDamage,
    this.frontPhotoPath,
    this.rearPhotoPath,
    this.fuelLevel,
  }) : assert(fuelLevel == null || (fuelLevel >= 0 && fuelLevel <= 100));

  final bool parkedInAllowedArea;
  final bool personalBelongingsRemoved;
  final bool keyLeftInside;
  final bool windowsClosed;
  final bool hasNewDamage;
  final String? frontPhotoPath;
  final String? rearPhotoPath;
  final int? fuelLevel;

  bool get isReadyToComplete =>
      parkedInAllowedArea &&
      personalBelongingsRemoved &&
      keyLeftInside &&
      windowsClosed &&
      frontPhotoPath?.trim().isNotEmpty == true &&
      rearPhotoPath?.trim().isNotEmpty == true;
}
