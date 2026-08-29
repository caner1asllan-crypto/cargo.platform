/// How a customer intends to reserve a vehicle.
enum ReservationType { instant, scheduled, multiDay }

/// Provider-independent lifecycle presented by the Rental Engine.
///
/// Existing booking and rental records remain compatibility states. This
/// state joins them into one controlled customer journey without forcing
/// existing screens or API clients to change at once.
enum ReservationState {
  available,
  reserved,
  pickup,
  active,
  returnPending,
  completed,
  cancelled,
  expired,
  noShow,
  extended,
  incident,
  disputed,
}

/// Runtime rules supplied by backend/config in production.
class RentalEngineConfig {
  const RentalEngineConfig({
    this.pickupWindowMinutes = 15,
    this.paymentHoldMinutes = 10,
    this.reservationAdvanceDays = 90,
    this.maximumRentalDays = 30,
    this.minimumRentalMinutes = 30,
    this.maximumPickupDistanceMeters = 250,
    this.freeCancellationMinutesBeforeStart = 60,
    this.requireDropoffZone = true,
    this.extensionOptionsMinutes = const <int>[30, 60, 180, 360],
  }) : assert(pickupWindowMinutes > 0),
       assert(paymentHoldMinutes > 0),
       assert(reservationAdvanceDays > 0),
       assert(maximumRentalDays > 0),
       assert(minimumRentalMinutes > 0),
       assert(maximumPickupDistanceMeters > 0);

  final int pickupWindowMinutes;
  final int paymentHoldMinutes;
  final int reservationAdvanceDays;
  final int maximumRentalDays;
  final int minimumRentalMinutes;
  final int maximumPickupDistanceMeters;
  final int freeCancellationMinutesBeforeStart;
  final bool requireDropoffZone;
  final List<int> extensionOptionsMinutes;

  Duration get pickupWindow => Duration(minutes: pickupWindowMinutes);
  Duration get paymentHold => Duration(minutes: paymentHoldMinutes);
  Duration get maximumAdvance => Duration(days: reservationAdvanceDays);
  Duration get maximumRental => Duration(days: maximumRentalDays);
  Duration get minimumRental => Duration(minutes: minimumRentalMinutes);
}
