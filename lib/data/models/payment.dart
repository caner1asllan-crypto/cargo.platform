import 'enums.dart';

class PaymentMethod {
  const PaymentMethod({
    required this.id,
    required this.type,
    required this.displayName,
    this.lastFour,
    this.brand,
    this.isDefault = false,
    this.isMock = true,
  });

  final String id;
  final PaymentMethodType type;
  final String displayName;
  final String? lastFour;
  final String? brand;
  final bool isDefault;
  final bool isMock;
}

class PaymentRequest {
  const PaymentRequest({
    required this.bookingId,
    required this.paymentMethodId,
    required this.amount,
    this.currencyCode = 'TRY',
    this.idempotencyKey,
  });

  final String bookingId;
  final String paymentMethodId;
  final int amount;
  final String currencyCode;
  final String? idempotencyKey;
}

class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.bookingId,
    required this.paymentMethodId,
    required this.amount,
    required this.currencyCode,
    required this.status,
    required this.createdAt,
    this.idempotencyKey,
    this.failureMessage,
  });

  final String id;
  final String bookingId;
  final String paymentMethodId;
  final int amount;
  final String currencyCode;
  final PaymentStatus status;
  final DateTime createdAt;
  final String? idempotencyKey;
  final String? failureMessage;

  bool get isSuccessful => status == PaymentStatus.succeeded;
}
