import '../models/booking.dart';
import '../models/rental_notification.dart';

abstract interface class RentalNotificationService {
  Future<List<ScheduledRentalNotification>> scheduleForBooking(Booking booking);

  Future<void> cancelForBooking(String bookingId);

  Future<List<ScheduledRentalNotification>> getScheduled({String? bookingId});
}
