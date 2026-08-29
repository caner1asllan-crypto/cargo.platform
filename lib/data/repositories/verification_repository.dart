import '../models/enums.dart';
import '../models/verification.dart';

abstract interface class VerificationRepository {
  Stream<List<VerificationItem>> watchVerificationItems(String userId);
  Future<List<VerificationItem>> getVerificationItems(String userId);
  Future<VerificationItem> startVerification(
    String userId,
    VerificationType type,
  );
  Future<void> completeVerificationDemo(String userId, VerificationType type);
  Future<void> completeDriverVerificationDemo(String userId);
  Future<void> resetDriverVerificationDemo(String userId);
}
