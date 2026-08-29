import 'package:cargo_mobile/app/demo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rental completion clears actionable demo flow flags', () {
    final controller = DemoFlowController()
      ..markReservationCreated()
      ..markVehicleUnlocked()
      ..markRentalStarted()
      ..markRentalCompleted();

    expect(controller.state.hasActiveReservation, isFalse);
    expect(controller.state.isVehicleUnlocked, isFalse);
    expect(controller.state.isRentalActive, isFalse);
    expect(controller.state.isRentalCompleted, isTrue);
  });
}
