import '../../mock/mock_backend_state.dart';
import '../../models/booking.dart';
import '../../models/rental_notification.dart';
import '../rental_notification_service.dart';

class MockRentalNotificationService implements RentalNotificationService {
  const MockRentalNotificationService({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<ScheduledRentalNotification>> scheduleForBooking(
    Booking booking,
  ) async {
    await _wait();
    final now = backend.now();
    final candidates = <(RentalNotificationType, DateTime)>[
      (
        RentalNotificationType.reservationDayBefore,
        booking.startAt.subtract(const Duration(hours: 24)),
      ),
      (
        RentalNotificationType.reservationHourBefore,
        booking.startAt.subtract(const Duration(hours: 1)),
      ),
      (
        RentalNotificationType.reservationFifteenMinutesBefore,
        booking.startAt.subtract(const Duration(minutes: 15)),
      ),
      if (booking.pickupWindowStartsAt != null)
        (RentalNotificationType.pickupStarted, booking.pickupWindowStartsAt!),
      if (booking.pickupWindowExpiresAt != null)
        (
          RentalNotificationType.pickupExpiring,
          booking.pickupWindowExpiresAt!.subtract(const Duration(minutes: 5)),
        ),
    ];
    final scheduled = <ScheduledRentalNotification>[
      for (final candidate in candidates)
        if (!candidate.$2.isBefore(now))
          ScheduledRentalNotification(
            id: backend.nextId('notification'),
            bookingId: booking.id,
            type: candidate.$1,
            deliverAt: candidate.$2,
          ),
    ];
    backend.replaceNotificationsForBooking(booking.id, scheduled);
    return List<ScheduledRentalNotification>.unmodifiable(scheduled);
  }

  @override
  Future<void> cancelForBooking(String bookingId) async {
    await _wait();
    final cancelledAt = backend.now();
    final updated = backend.notifications
        .where((notification) => notification.bookingId == bookingId)
        .map((notification) => notification.copyWith(cancelledAt: cancelledAt))
        .toList(growable: false);
    backend.replaceNotificationsForBooking(bookingId, updated);
  }

  @override
  Future<List<ScheduledRentalNotification>> getScheduled({
    String? bookingId,
  }) async {
    await _wait();
    return List<ScheduledRentalNotification>.unmodifiable(
      backend.notifications.where(
        (notification) =>
            notification.isPending &&
            (bookingId == null || notification.bookingId == bookingId),
      ),
    );
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
