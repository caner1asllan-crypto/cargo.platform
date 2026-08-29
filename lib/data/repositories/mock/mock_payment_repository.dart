import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/enums.dart';
import '../../models/payment.dart';
import '../booking_repository.dart';
import '../payment_repository.dart';

class MockPaymentRepository implements PaymentRepository {
  MockPaymentRepository({
    required this.backend,
    required this.bookingRepository,
    this.latency = Duration.zero,
  });

  final MockBackendState backend;
  final BookingRepository bookingRepository;
  final Duration latency;

  @override
  Future<List<PaymentMethod>> getPaymentMethods() async {
    await _wait();
    return MockData.paymentMethods;
  }

  @override
  Future<List<PaymentTransaction>> getTransactions() async {
    await _wait();
    return backend.transactions;
  }

  @override
  Future<PaymentTransaction> processPayment(PaymentRequest request) async {
    await _wait();
    return backend.runExclusive<PaymentTransaction>(
      'booking-payment:${request.bookingId}',
      () async {
        final idempotencyKey = request.idempotencyKey?.trim();
        if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
          final replay = backend.transactionByIdempotencyKey(idempotencyKey);
          if (replay != null) return replay;
        }

        final booking = backend.bookingById(request.bookingId);
        if (booking == null) {
          throw const DataException(
            'Rezervasyon bulunamadı.',
            code: 'booking_not_found',
          );
        }
        if (booking.priceBreakdown.total != request.amount) {
          throw const DataException(
            'Ödeme tutarı eşleşmiyor.',
            code: 'amount_mismatch',
          );
        }
        if (!MockData.paymentMethods.any(
          (PaymentMethod method) => method.id == request.paymentMethodId,
        )) {
          throw const DataException(
            'Ödeme yöntemi bulunamadı.',
            code: 'payment_method_not_found',
          );
        }

        final successful = backend.successfulTransactionForBooking(booking.id);
        if (successful != null) {
          final samePayment =
              successful.amount == request.amount &&
              successful.currencyCode == request.currencyCode &&
              successful.paymentMethodId == request.paymentMethodId;
          if (samePayment) return successful;
          throw const DataException(
            'Bu rezervasyon için ödeme daha önce tamamlandı.',
            code: 'payment_already_succeeded',
          );
        }
        if (booking.status != BookingStatus.awaitingPayment) {
          throw const DataException(
            'Rezervasyon bu ödeme işlemi için uygun durumda değil.',
            code: 'invalid_booking_state',
          );
        }

        final succeeds = backend.settings.paymentSucceeds;
        final transaction = PaymentTransaction(
          id: backend.nextId('payment'),
          bookingId: request.bookingId,
          paymentMethodId: request.paymentMethodId,
          amount: request.amount,
          currencyCode: request.currencyCode,
          status: succeeds ? PaymentStatus.succeeded : PaymentStatus.failed,
          createdAt: backend.now(),
          idempotencyKey: idempotencyKey,
          failureMessage: succeeds ? null : 'Demo ödeme başarısız senaryosu.',
        );
        backend.addTransaction(transaction);
        if (succeeds) {
          await bookingRepository.confirmBooking(request.bookingId);
        }
        return transaction;
      },
    );
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
