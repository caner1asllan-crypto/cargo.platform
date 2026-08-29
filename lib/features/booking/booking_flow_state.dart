import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/rental_engine.dart';

class PendingBookingSelection {
  const PendingBookingSelection({
    required this.startAt,
    required this.endAt,
    required this.reservationType,
  });

  final DateTime startAt;
  final DateTime endAt;
  final ReservationType reservationType;

  Duration get duration => endAt.difference(startAt);
}

/// Short-lived UI state carried between booking and payment routes.
/// The booking itself is only persisted after payment confirmation begins.
final pendingBookingStartProvider = StateProvider.family<DateTime?, String>(
  (ref, vehicleId) => null,
);

/// Carries the server-priced V2 interval between booking and checkout.
/// The repository remains authoritative and validates the range again.
final pendingBookingSelectionProvider =
    StateProvider.family<PendingBookingSelection?, String>(
      (ref, vehicleId) => null,
    );
