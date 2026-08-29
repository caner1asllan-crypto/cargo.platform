import '../data_exception.dart';
import '../models/rental_engine.dart';

abstract final class ReservationStateMachine {
  static const Map<ReservationState, Set<ReservationState>> _transitions =
      <ReservationState, Set<ReservationState>>{
        ReservationState.available: <ReservationState>{
          ReservationState.reserved,
        },
        ReservationState.reserved: <ReservationState>{
          ReservationState.pickup,
          ReservationState.cancelled,
          ReservationState.expired,
          ReservationState.noShow,
        },
        ReservationState.pickup: <ReservationState>{
          ReservationState.active,
          ReservationState.cancelled,
          ReservationState.noShow,
        },
        ReservationState.active: <ReservationState>{
          ReservationState.extended,
          ReservationState.returnPending,
          ReservationState.incident,
        },
        ReservationState.extended: <ReservationState>{
          ReservationState.active,
          ReservationState.returnPending,
          ReservationState.incident,
        },
        ReservationState.incident: <ReservationState>{
          ReservationState.returnPending,
          ReservationState.disputed,
        },
        ReservationState.returnPending: <ReservationState>{
          ReservationState.completed,
          ReservationState.disputed,
        },
        ReservationState.disputed: <ReservationState>{
          ReservationState.completed,
          ReservationState.cancelled,
        },
        ReservationState.completed: <ReservationState>{},
        ReservationState.cancelled: <ReservationState>{},
        ReservationState.expired: <ReservationState>{},
        ReservationState.noShow: <ReservationState>{},
      };

  static bool canTransition(
    ReservationState current,
    ReservationState target,
  ) => current == target || (_transitions[current]?.contains(target) ?? false);

  static void ensureTransition(
    ReservationState current,
    ReservationState target,
  ) {
    if (canTransition(current, target)) return;
    throw const DataException(
      'Rezervasyon bu duruma geçirilemez.',
      code: 'invalid_reservation_transition',
    );
  }
}
