import '../models/geo_point.dart';
import '../models/rental.dart';

abstract interface class RentalRepository {
  Stream<Rental?> watchActiveRental();
  Future<Rental?> getActiveRental();

  /// V1 compatibility entry point. New flows should call [beginPickup].
  Future<Rental> prepareRental(String bookingId);

  /// Starts the pickup procedure after the booking window becomes active.
  Future<Rental> beginPickup(String bookingId);

  /// V1 compatibility entry point. New flows should call [activateRental].
  Future<Rental> startRental(String rentalId);

  /// Creates the billable backend start timestamp.
  Future<Rental> activateRental(String rentalId);

  Future<RentalExtension> extendRental(String rentalId, Duration extension);

  Future<Rental> completeRental(
    String rentalId,
    RentalCompletionChecklist checklist, {
    GeoPoint? dropoffLocation,
  });

  Future<Rental> completeRentalInZone(
    String rentalId,
    RentalCompletionChecklist checklist,
    GeoPoint dropoffLocation,
  );
}
