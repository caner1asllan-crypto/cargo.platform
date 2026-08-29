import 'enums.dart';
import 'pricing.dart';
import 'rental_engine.dart';

class BookingDraft {
  const BookingDraft({
    required this.vehicleId,
    required this.packageId,
    required this.startAt,
    this.endAt,
    this.reservationType = ReservationType.scheduled,
    this.idempotencyKey,
  });

  final String vehicleId;
  final String packageId;
  final DateTime startAt;
  final DateTime? endAt;
  final ReservationType reservationType;
  final String? idempotencyKey;
}

class Booking {
  const Booking({
    required this.id,
    required this.userId,
    required this.vehicleId,
    required this.packageId,
    required this.startAt,
    required this.estimatedEndAt,
    required this.priceBreakdown,
    required this.status,
    required this.createdAt,
    this.reservationType = ReservationType.scheduled,
    this.reservationState,
    this.pickupWindowStartsAt,
    this.pickupWindowExpiresAt,
    this.pickupStartedAt,
    this.idempotencyKey,
  });

  final String id;
  final String userId;
  final String vehicleId;
  final String packageId;
  final DateTime startAt;
  final DateTime estimatedEndAt;
  final PriceBreakdown priceBreakdown;
  final BookingStatus status;
  final DateTime createdAt;
  final ReservationType reservationType;
  final ReservationState? reservationState;
  final DateTime? pickupWindowStartsAt;
  final DateTime? pickupWindowExpiresAt;
  final DateTime? pickupStartedAt;
  final String? idempotencyKey;

  DateTime get reservationCreatedAt => createdAt;
  DateTime get endAt => estimatedEndAt;

  ReservationState get effectiveReservationState =>
      reservationState ??
      switch (status) {
        BookingStatus.draft ||
        BookingStatus.awaitingPayment ||
        BookingStatus.confirmed => ReservationState.reserved,
        BookingStatus.active => ReservationState.active,
        BookingStatus.completed => ReservationState.completed,
        BookingStatus.cancelled => ReservationState.cancelled,
      };

  bool overlaps(DateTime otherStart, DateTime otherEnd) =>
      startAt.isBefore(otherEnd) && otherStart.isBefore(estimatedEndAt);

  bool isPickupWindowActiveAt(DateTime instant) {
    final startsAt = pickupWindowStartsAt;
    final expiresAt = pickupWindowExpiresAt;
    return startsAt != null &&
        expiresAt != null &&
        !instant.isBefore(startsAt) &&
        instant.isBefore(expiresAt);
  }

  bool get blocksAvailability =>
      status == BookingStatus.awaitingPayment ||
      status == BookingStatus.confirmed ||
      status == BookingStatus.active;

  Booking copyWith({
    BookingStatus? status,
    DateTime? estimatedEndAt,
    PriceBreakdown? priceBreakdown,
    ReservationState? reservationState,
    DateTime? pickupWindowStartsAt,
    DateTime? pickupWindowExpiresAt,
    DateTime? pickupStartedAt,
  }) => Booking(
    id: id,
    userId: userId,
    vehicleId: vehicleId,
    packageId: packageId,
    startAt: startAt,
    estimatedEndAt: estimatedEndAt ?? this.estimatedEndAt,
    priceBreakdown: priceBreakdown ?? this.priceBreakdown,
    status: status ?? this.status,
    createdAt: createdAt,
    reservationType: reservationType,
    reservationState: reservationState ?? this.reservationState,
    pickupWindowStartsAt: pickupWindowStartsAt ?? this.pickupWindowStartsAt,
    pickupWindowExpiresAt: pickupWindowExpiresAt ?? this.pickupWindowExpiresAt,
    pickupStartedAt: pickupStartedAt ?? this.pickupStartedAt,
    idempotencyKey: idempotencyKey,
  );
}
