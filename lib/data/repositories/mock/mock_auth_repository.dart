import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/user_profile.dart';
import '../auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository({required this.backend, this.latency = Duration.zero});

  final MockBackendState backend;
  final Duration latency;

  @override
  Stream<UserProfile?> watchCurrentUser() => backend.watchUser();

  @override
  Future<UserProfile?> getCurrentUser() async {
    await _wait();
    return backend.currentUser;
  }

  @override
  Future<OtpChallenge> requestOtp(String phone) async {
    await _wait();
    final normalized = phone.replaceAll(RegExp(r'\s+'), '');
    if (normalized.length < 10) {
      throw const DataException(
        'Geçerli bir telefon numarası girin.',
        code: 'invalid_phone',
      );
    }
    return OtpChallenge(
      id: backend.nextId('otp'),
      phone: phone,
      expiresAt: backend.now().add(const Duration(minutes: 2)),
      demoCode: demoOtpCode,
    );
  }

  @override
  Future<UserProfile> verifyOtp({
    required OtpChallenge challenge,
    required String code,
  }) async {
    await _wait();
    if (backend.now().isAfter(challenge.expiresAt)) {
      throw const DataException(
        'Doğrulama kodunun süresi doldu.',
        code: 'otp_expired',
      );
    }
    if (code != challenge.demoCode) {
      throw const DataException('Doğrulama kodu hatalı.', code: 'invalid_otp');
    }
    final user = MockData.unverifiedUser.copyWith(phone: challenge.phone);
    backend.setCurrentUser(user);
    return user;
  }

  @override
  Future<UserProfile> signInDemo({bool verified = false}) async {
    await _wait();
    final user = verified ? MockData.verifiedUser : MockData.unverifiedUser;
    backend.setCurrentUser(user);
    return user;
  }

  @override
  Future<UserProfile> updateProfile({
    String? fullName,
    String? email,
    String? avatar,
  }) async {
    await _wait();
    final current = backend.currentUser;
    if (current == null) {
      throw const DataException('Oturum bulunamadı.', code: 'unauthenticated');
    }
    final updated = current.copyWith(
      fullName: fullName,
      email: email,
      avatar: avatar,
    );
    backend.setCurrentUser(updated);
    return updated;
  }

  @override
  Future<void> signOut() async {
    await _wait();
    backend.setCurrentUser(null);
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
