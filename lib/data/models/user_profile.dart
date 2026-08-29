import 'enums.dart';
import 'verification.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.avatar,
    required this.driverStatus,
    required this.verificationProgress,
    required this.verificationItems,
    required this.trustLevel,
    required this.favoriteVehicleIds,
  }) : assert(verificationProgress >= 0 && verificationProgress <= 100);

  final String id;
  final String fullName;
  final String phone;
  final String email;
  final String avatar;
  final DriverStatus driverStatus;
  final int verificationProgress;
  final List<VerificationItem> verificationItems;
  final TrustLevel trustLevel;
  final Set<String> favoriteVehicleIds;

  bool get canBook => driverStatus == DriverStatus.verified;

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? email,
    String? avatar,
    DriverStatus? driverStatus,
    int? verificationProgress,
    List<VerificationItem>? verificationItems,
    TrustLevel? trustLevel,
    Set<String>? favoriteVehicleIds,
  }) => UserProfile(
    id: id,
    fullName: fullName ?? this.fullName,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    avatar: avatar ?? this.avatar,
    driverStatus: driverStatus ?? this.driverStatus,
    verificationProgress: verificationProgress ?? this.verificationProgress,
    verificationItems: verificationItems ?? this.verificationItems,
    trustLevel: trustLevel ?? this.trustLevel,
    favoriteVehicleIds: favoriteVehicleIds ?? this.favoriteVehicleIds,
  );
}
