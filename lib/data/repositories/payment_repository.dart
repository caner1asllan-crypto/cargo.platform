import '../models/payment.dart';

abstract interface class PaymentRepository {
  Future<List<PaymentMethod>> getPaymentMethods();
  Future<List<PaymentTransaction>> getTransactions();
  Future<PaymentTransaction> processPayment(PaymentRequest request);
}
