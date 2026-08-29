import '../models/booking.dart';

abstract interface class BookingRepository {
  Stream<List<Booking>> watchBookings();
  Future<List<Booking>> getBookings();
  Future<Booking?> getBookingById(String bookingId);
  Future<Booking> createBooking(BookingDraft draft);
  Future<Booking> confirmBooking(String bookingId);
  Future<Booking> activatePickup(String bookingId);
  Future<List<Booking>> refreshLifecycle();
  Future<void> cancelBooking(String bookingId);
}
