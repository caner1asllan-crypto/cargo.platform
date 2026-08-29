import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/enums.dart';
import '../../models/verification.dart';
import '../verification_repository.dart';

class MockVerificationRepository implements VerificationRepository {
  MockVerificationRepository({
    required this.backend,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final Duration latency;

  @override
  Stream<List<VerificationItem>> watchVerificationItems(String userId) =>
      backend.watchVerificationItems();

  @override
  Future<List<VerificationItem>> getVerificationItems(String userId) async {
    await _wait();
    _guardUser(userId);
    return backend.currentUser!.verificationItems;
  }

  @override
  Future<VerificationItem> startVerification(
    String userId,
    VerificationType type,
  ) async {
    await _wait();
    _guardUser(userId);
    final items = List<VerificationItem>.of(
      backend.currentUser!.verificationItems,
    );
    final index = items.indexWhere(
      (VerificationItem item) => item.type == type,
    );
    if (index < 0) {
      throw const DataException(
        'Doğrulama adımı bulunamadı.',
        code: 'verification_not_found',
      );
    }
    items[index] = items[index].copyWith(
      status: VerificationStatus.underReview,
    );
    backend.updateVerificationItems(items);
    return items[index];
  }

  @override
  Future<void> completeVerificationDemo(
    String userId,
    VerificationType type,
  ) async {
    await _wait();
    _guardUser(userId);
    final items = List<VerificationItem>.of(
      backend.currentUser!.verificationItems,
    );
    final index = items.indexWhere(
      (VerificationItem item) => item.type == type,
    );
    if (index < 0) {
      throw const DataException(
        'Doğrulama adımı bulunamadı.',
        code: 'verification_not_found',
      );
    }
    items[index] = items[index].copyWith(
      status: VerificationStatus.verified,
      updatedAt: backend.now(),
    );
    backend.updateVerificationItems(items);
  }

  @override
  Future<void> completeDriverVerificationDemo(String userId) async {
    await _wait();
    _guardUser(userId);
    backend.updateVerificationItems(MockData.verifiedItems);
  }

  @override
  Future<void> resetDriverVerificationDemo(String userId) async {
    await _wait();
    _guardUser(userId);
    backend.updateVerificationItems(MockData.unverifiedItems);
  }

  void _guardUser(String userId) {
    if (backend.currentUser?.id != userId) {
      throw const DataException(
        'Kullanıcı bulunamadı.',
        code: 'user_not_found',
      );
    }
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
