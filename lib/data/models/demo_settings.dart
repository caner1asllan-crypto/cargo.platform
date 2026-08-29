import 'enums.dart';

class DemoSettings {
  const DemoSettings({
    this.isEnabled = true,
    this.userIsVerified = false,
    this.paymentSucceeds = true,
    this.unlockSucceeds = true,
    this.vehicleStatusOverrides = const <String, VehicleStatus>{},
  });

  final bool isEnabled;
  final bool userIsVerified;
  final bool paymentSucceeds;
  final bool unlockSucceeds;
  final Map<String, VehicleStatus> vehicleStatusOverrides;

  /// Readable alias used by presentation/demo controls.
  bool get isVerified => userIsVerified;

  DemoSettings copyWith({
    bool? isEnabled,
    bool? userIsVerified,
    bool? paymentSucceeds,
    bool? unlockSucceeds,
    Map<String, VehicleStatus>? vehicleStatusOverrides,
  }) => DemoSettings(
    isEnabled: isEnabled ?? this.isEnabled,
    userIsVerified: userIsVerified ?? this.userIsVerified,
    paymentSucceeds: paymentSucceeds ?? this.paymentSucceeds,
    unlockSucceeds: unlockSucceeds ?? this.unlockSucceeds,
    vehicleStatusOverrides:
        vehicleStatusOverrides ?? this.vehicleStatusOverrides,
  );
}
