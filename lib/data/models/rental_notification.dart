enum RentalNotificationType {
  reservationDayBefore,
  reservationHourBefore,
  reservationFifteenMinutesBefore,
  pickupStarted,
  pickupExpiring,
  reservationExpired,
}

class ScheduledRentalNotification {
  const ScheduledRentalNotification({
    required this.id,
    required this.bookingId,
    required this.type,
    required this.deliverAt,
    this.deliveredAt,
    this.cancelledAt,
  });

  final String id;
  final String bookingId;
  final RentalNotificationType type;
  final DateTime deliverAt;
  final DateTime? deliveredAt;
  final DateTime? cancelledAt;

  bool get isPending => deliveredAt == null && cancelledAt == null;

  ScheduledRentalNotification copyWith({
    DateTime? deliveredAt,
    DateTime? cancelledAt,
  }) => ScheduledRentalNotification(
    id: id,
    bookingId: bookingId,
    type: type,
    deliverAt: deliverAt,
    deliveredAt: deliveredAt ?? this.deliveredAt,
    cancelledAt: cancelledAt ?? this.cancelledAt,
  );
}
