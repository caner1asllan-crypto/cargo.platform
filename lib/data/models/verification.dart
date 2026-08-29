import 'enums.dart';

class VerificationItem {
  const VerificationItem({
    required this.type,
    required this.status,
    required this.progressWeight,
    this.updatedAt,
    this.note,
    this.verificationProvider,
    this.verificationReference,
    this.verifiedAt,
    this.expiresAt,
  }) : assert(progressWeight >= 0 && progressWeight <= 100);

  final VerificationType type;
  final VerificationStatus status;
  final int progressWeight;
  final DateTime? updatedAt;
  final String? note;

  /// Result metadata only; raw identity documents are not stored here.
  final String? verificationProvider;
  final String? verificationReference;
  final DateTime? verifiedAt;
  final DateTime? expiresAt;

  bool get isComplete =>
      status == VerificationStatus.verified ||
      status == VerificationStatus.notRequired;

  VerificationItem copyWith({
    VerificationStatus? status,
    DateTime? updatedAt,
    String? note,
    String? verificationProvider,
    String? verificationReference,
    DateTime? verifiedAt,
    DateTime? expiresAt,
  }) => VerificationItem(
    type: type,
    status: status ?? this.status,
    progressWeight: progressWeight,
    updatedAt: updatedAt ?? this.updatedAt,
    note: note ?? this.note,
    verificationProvider: verificationProvider ?? this.verificationProvider,
    verificationReference: verificationReference ?? this.verificationReference,
    verifiedAt: verifiedAt ?? this.verifiedAt,
    expiresAt: expiresAt ?? this.expiresAt,
  );
}
