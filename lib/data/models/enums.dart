enum Transmission { automatic, manual }

enum FuelType { gasoline, diesel, hybrid, electric }

enum VehicleSegment { economy, comfort, suv }

enum VehicleStatus {
  available,
  reserved,
  inUse,
  offline,
  maintenance,
  disabled,
}

enum VehicleFeature {
  airConditioning,
  bluetooth,
  carPlay,
  androidAuto,
  rearCamera,
  cruiseControl,
  parkingSensors,
}

enum DriverStatus {
  registered,
  verificationRequired,
  underReview,
  verified,
  restricted,
}

enum TrustLevel { standard, trusted, premium }

enum VerificationType {
  identity,
  driverLicense,
  phone,
  paymentMethod,
  address,
  employment,
  additionalVerification,
  additionalRiskCheck,
}

enum VerificationStatus {
  pending,
  underReview,
  verified,
  notRequired,
  rejected,
}

enum PricingDuration { oneHour, threeHours, sixHours, twentyFourHours }

enum BookingStatus {
  draft,
  awaitingPayment,
  confirmed,
  active,
  completed,
  cancelled,
}

enum PaymentStatus { pending, processing, succeeded, failed, refunded }

enum PaymentMethodType { card, applePay, googlePay }

enum RentalStatus {
  awaitingVehicleAccess,
  ready,
  active,
  completing,
  completed,
  cancelled,
}

enum VehicleAccessState { locked, connecting, unlocked, locking, failed }

enum VehicleConnectivityStatus { disconnected, connecting, connected, failed }

enum VehicleConnectivityCapability { location, lock, unlock, telemetry }

extension TransmissionLabel on Transmission {
  String get label => switch (this) {
    Transmission.automatic => 'Otomatik',
    Transmission.manual => 'Manuel',
  };
}

extension FuelTypeLabel on FuelType {
  String get label => switch (this) {
    FuelType.gasoline => 'Benzin',
    FuelType.diesel => 'Dizel',
    FuelType.hybrid => 'Hibrit',
    FuelType.electric => 'Elektrik',
  };
}

extension VehicleSegmentLabel on VehicleSegment {
  String get label => switch (this) {
    VehicleSegment.economy => 'Ekonomi',
    VehicleSegment.comfort => 'Comfort',
    VehicleSegment.suv => 'SUV',
  };
}

extension VehicleStatusLabel on VehicleStatus {
  String get label => switch (this) {
    VehicleStatus.available => 'Müsait',
    VehicleStatus.reserved => 'Rezerve',
    VehicleStatus.inUse => 'Kullanımda',
    VehicleStatus.offline => 'Çevrimdışı',
    VehicleStatus.maintenance => 'Bakımda',
    VehicleStatus.disabled => 'Devre Dışı',
  };
}

extension VehicleFeatureLabel on VehicleFeature {
  String get label => switch (this) {
    VehicleFeature.airConditioning => 'Klima',
    VehicleFeature.bluetooth => 'Bluetooth',
    VehicleFeature.carPlay => 'CarPlay',
    VehicleFeature.androidAuto => 'Android Auto',
    VehicleFeature.rearCamera => 'Geri Görüş Kamerası',
    VehicleFeature.cruiseControl => 'Hız Sabitleyici',
    VehicleFeature.parkingSensors => 'Park Sensörü',
  };
}

extension DriverStatusLabel on DriverStatus {
  String get label => switch (this) {
    DriverStatus.registered => 'Kayıtlı',
    DriverStatus.verificationRequired => 'Doğrulama Gerekli',
    DriverStatus.underReview => 'İnceleniyor',
    DriverStatus.verified => 'Onaylı Sürücü',
    DriverStatus.restricted => 'Kısıtlı',
  };
}

extension VerificationStatusLabel on VerificationStatus {
  String get label => switch (this) {
    VerificationStatus.pending => 'Bekliyor',
    VerificationStatus.underReview => 'İnceleniyor',
    VerificationStatus.verified => 'Doğrulandı',
    VerificationStatus.notRequired => 'Gerekli Değil',
    VerificationStatus.rejected => 'Reddedildi',
  };
}

extension VerificationTypeLabel on VerificationType {
  String get label => switch (this) {
    VerificationType.identity => 'Kimlik',
    VerificationType.driverLicense => 'Ehliyet',
    VerificationType.phone => 'Telefon',
    VerificationType.paymentMethod => 'Ödeme Yöntemi',
    VerificationType.address => 'Adres',
    VerificationType.employment => 'Çalışma Bilgisi',
    VerificationType.additionalVerification => 'Ek Doğrulama',
    VerificationType.additionalRiskCheck => 'Ek Risk Kontrolü',
  };
}

extension PricingDurationValue on PricingDuration {
  Duration get duration => switch (this) {
    PricingDuration.oneHour => const Duration(hours: 1),
    PricingDuration.threeHours => const Duration(hours: 3),
    PricingDuration.sixHours => const Duration(hours: 6),
    PricingDuration.twentyFourHours => const Duration(hours: 24),
  };

  String get label => switch (this) {
    PricingDuration.oneHour => '1 Saat',
    PricingDuration.threeHours => '3 Saat',
    PricingDuration.sixHours => '6 Saat',
    PricingDuration.twentyFourHours => '24 Saat',
  };
}
