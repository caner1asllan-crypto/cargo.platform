import '../models/user_profile.dart';

/// Single source of truth for the OTP shown and accepted by the mock auth flow.
const String demoOtpCode = '246810';

class OtpChallenge {
  const OtpChallenge({
    required this.id,
    required this.phone,
    required this.expiresAt,
    this.demoCode,
  });

  final String id;
  final String phone;
  final DateTime expiresAt;
  final String? demoCode;
}

abstract interface class AuthRepository {
  Stream<UserProfile?> watchCurrentUser();
  Future<UserProfile?> getCurrentUser();
  Future<OtpChallenge> requestOtp(String phone);
  Future<UserProfile> verifyOtp({
    required OtpChallenge challenge,
    required String code,
  });
  Future<UserProfile> signInDemo({bool verified = false});
  Future<UserProfile> updateProfile({
    String? fullName,
    String? email,
    String? avatar,
  });
  Future<void> signOut();
}
