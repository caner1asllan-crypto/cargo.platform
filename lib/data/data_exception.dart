class DataException implements Exception {
  const DataException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => 'DataException($code): $message';
}

class DriverVerificationRequiredException extends DataException {
  const DriverVerificationRequiredException()
    : super(
        'Araç kiralayabilmek için sürücü doğrulaması tamamlanmalıdır.',
        code: 'driver_verification_required',
      );
}

class VehicleAccessException extends DataException {
  const VehicleAccessException([super.message = 'Araçla bağlantı kurulamadı.'])
    : super(code: 'vehicle_access_failed');
}

class PaymentFailedException extends DataException {
  const PaymentFailedException([super.message = 'Ödeme tamamlanamadı.'])
    : super(code: 'payment_failed');
}
