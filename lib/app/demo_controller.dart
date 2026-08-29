import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lightweight UI lifecycle state for the investor demo. Failure switches and
/// driver verification live in the repository-backed `demoModeProvider`.
class DemoFlowState {
  const DemoFlowState({
    this.hasActiveReservation = false,
    this.isVehicleUnlocked = false,
    this.isRentalActive = false,
    this.isRentalCompleted = false,
  });

  final bool hasActiveReservation;
  final bool isVehicleUnlocked;
  final bool isRentalActive;
  final bool isRentalCompleted;

  DemoFlowState copyWith({
    bool? hasActiveReservation,
    bool? isVehicleUnlocked,
    bool? isRentalActive,
    bool? isRentalCompleted,
  }) {
    return DemoFlowState(
      hasActiveReservation: hasActiveReservation ?? this.hasActiveReservation,
      isVehicleUnlocked: isVehicleUnlocked ?? this.isVehicleUnlocked,
      isRentalActive: isRentalActive ?? this.isRentalActive,
      isRentalCompleted: isRentalCompleted ?? this.isRentalCompleted,
    );
  }
}

class DemoFlowController extends StateNotifier<DemoFlowState> {
  DemoFlowController() : super(const DemoFlowState());

  void markReservationCreated() =>
      state = state.copyWith(hasActiveReservation: true);

  void markVehicleUnlocked() => state = state.copyWith(isVehicleUnlocked: true);

  void markRentalStarted() => state = state.copyWith(isRentalActive: true);

  void markRentalCompleted() => state = state.copyWith(
    hasActiveReservation: false,
    isVehicleUnlocked: false,
    isRentalActive: false,
    isRentalCompleted: true,
  );

  void reset() => state = const DemoFlowState();
}

final demoFlowProvider =
    StateNotifierProvider<DemoFlowController, DemoFlowState>((ref) {
      return DemoFlowController();
    });
