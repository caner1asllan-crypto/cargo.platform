import 'dart:async';

import '../models/booking.dart';
import '../models/demo_settings.dart';
import '../models/enums.dart';
import '../models/payment.dart';
import '../models/rental.dart';
import '../models/rental_engine.dart';
import '../models/rental_notification.dart';
import '../models/user_profile.dart';
import '../models/vehicle_availability.dart';
import '../models/vehicle_damage.dart';
import '../models/verification.dart';
import 'mock_data.dart';
import 'mock_rental_engine_data.dart';

/// Shared, in-memory state used by every mock repository.
///
/// Keeping this state below the repository contracts mirrors a backend session
/// and prevents screens from owning or duplicating demo records.
class MockBackendState {
  MockBackendState({
    DateTime Function()? clock,
    this.rentalEngineConfig = const RentalEngineConfig(),
  }) : _clock = clock ?? DateTime.now,
       _currentUser = MockData.unverifiedUser,
       _knownDamages = List<VehicleDamage>.of(MockRentalEngineData.damages);

  final DateTime Function() _clock;
  final RentalEngineConfig rentalEngineConfig;
  final StreamController<UserProfile?> _userController =
      StreamController<UserProfile?>.broadcast(sync: true);
  final StreamController<List<Booking>> _bookingController =
      StreamController<List<Booking>>.broadcast(sync: true);
  final StreamController<List<VerificationItem>> _verificationController =
      StreamController<List<VerificationItem>>.broadcast(sync: true);
  final StreamController<Rental?> _rentalController =
      StreamController<Rental?>.broadcast(sync: true);

  UserProfile? _currentUser;
  DemoSettings _settings = const DemoSettings();
  final List<Booking> _bookings = <Booking>[];
  final List<PaymentTransaction> _transactions = <PaymentTransaction>[];
  final List<VehicleAvailabilityWindow> _availabilityBlocks =
      <VehicleAvailabilityWindow>[];
  final List<VehicleDamage> _knownDamages;
  final List<DamageReport> _damageReports = <DamageReport>[];
  final List<RentalExtension> _rentalExtensions = <RentalExtension>[];
  final List<ScheduledRentalNotification> _notifications =
      <ScheduledRentalNotification>[];
  final Map<String, Future<void>> _operationTails = <String, Future<void>>{};
  Rental? _activeRental;
  int _sequence = 0;

  DateTime now() => _clock();
  DemoSettings get settings => _settings;
  UserProfile? get currentUser => _currentUser;
  List<Booking> get bookings => List<Booking>.unmodifiable(_bookings);
  List<PaymentTransaction> get transactions =>
      List<PaymentTransaction>.unmodifiable(_transactions);
  List<VehicleAvailabilityWindow> get availabilityBlocks =>
      List<VehicleAvailabilityWindow>.unmodifiable(_availabilityBlocks);
  List<VehicleDamage> get knownDamages =>
      List<VehicleDamage>.unmodifiable(_knownDamages);
  List<DamageReport> get damageReports =>
      List<DamageReport>.unmodifiable(_damageReports);
  List<RentalExtension> get rentalExtensions =>
      List<RentalExtension>.unmodifiable(_rentalExtensions);
  List<ScheduledRentalNotification> get notifications =>
      List<ScheduledRentalNotification>.unmodifiable(_notifications);
  Rental? get activeRental => _activeRental;

  /// Preserves the V1 catalogue status contract while interval availability
  /// remains range-aware through [hasBookingConflict].
  VehicleStatus vehicleStatus(String vehicleId, VehicleStatus fallback) {
    final instant = now();
    for (final booking in _bookings) {
      if (booking.vehicleId != vehicleId || !booking.blocksAvailability) {
        continue;
      }
      if (booking.status == BookingStatus.active) return VehicleStatus.inUse;
      return VehicleStatus.reserved;
    }

    for (final block in _availabilityBlocks) {
      if (block.vehicleId != vehicleId || !block.contains(instant)) continue;
      return switch (block.status) {
        VehicleAvailabilityStatus.maintenance => VehicleStatus.maintenance,
        VehicleAvailabilityStatus.offline ||
        VehicleAvailabilityStatus.businessBlock ||
        VehicleAvailabilityStatus.offlineReservation => VehicleStatus.offline,
        VehicleAvailabilityStatus.inUse => VehicleStatus.inUse,
        VehicleAvailabilityStatus.reserved => VehicleStatus.reserved,
        VehicleAvailabilityStatus.available => fallback,
      };
    }
    return _settings.vehicleStatusOverrides[vehicleId] ?? fallback;
  }

  bool hasBookingConflict(
    String vehicleId,
    DateTime startAt,
    DateTime endAt, {
    String? excludingBookingId,
  }) {
    for (final booking in _bookings) {
      if (booking.id == excludingBookingId ||
          booking.vehicleId != vehicleId ||
          !booking.blocksAvailability) {
        continue;
      }
      if (booking.overlaps(startAt, endAt)) return true;
    }
    return false;
  }

  bool hasAvailabilityBlockConflict(
    String vehicleId,
    DateTime startAt,
    DateTime endAt, {
    String? excludingBlockId,
  }) {
    for (final block in _availabilityBlocks) {
      if (block.id == excludingBlockId ||
          block.vehicleId != vehicleId ||
          !block.blocksBooking) {
        continue;
      }
      if (block.overlaps(startAt, endAt)) return true;
    }
    return false;
  }

  String nextId(String prefix) =>
      '$prefix-${now().microsecondsSinceEpoch}-${_sequence++}';

  /// Serializes mock mutations that share the same aggregate key.
  ///
  /// Production implementations must replace this process-local guard with a
  /// database transaction and row or advisory lock.
  Future<T> runExclusive<T>(
    String key,
    FutureOr<T> Function() operation,
  ) async {
    final predecessor = _operationTails[key] ?? Future<void>.value();
    final release = Completer<void>();
    final gate = release.future;
    _operationTails[key] = gate;

    await predecessor;
    try {
      return await operation();
    } finally {
      release.complete();
      if (identical(_operationTails[key], gate)) {
        _operationTails.remove(key);
      }
    }
  }

  Stream<UserProfile?> watchUser() async* {
    yield _currentUser;
    yield* _userController.stream;
  }

  Stream<List<Booking>> watchBookings() async* {
    yield bookings;
    yield* _bookingController.stream;
  }

  Stream<List<VerificationItem>> watchVerificationItems() async* {
    yield _currentUser?.verificationItems ?? const <VerificationItem>[];
    yield* _verificationController.stream;
  }

  Stream<Rental?> watchActiveRental() async* {
    yield _activeRental;
    yield* _rentalController.stream;
  }

  void setCurrentUser(UserProfile? user) {
    _currentUser = user;
    _userController.add(user);
    _verificationController.add(
      user?.verificationItems ?? const <VerificationItem>[],
    );
  }

  void applyDemoSettings(DemoSettings settings) {
    final verificationScenarioChanged =
        settings.userIsVerified != _settings.userIsVerified;
    _settings = settings;
    if (!verificationScenarioChanged) return;
    final current = _currentUser;
    if (current == null) return;
    final template = settings.userIsVerified
        ? MockData.verifiedUser
        : MockData.unverifiedUser;
    setCurrentUser(
      template.copyWith(favoriteVehicleIds: current.favoriteVehicleIds),
    );
  }

  void updateFavorites(Set<String> favorites) {
    final user = _currentUser;
    if (user == null) return;
    setCurrentUser(
      user.copyWith(favoriteVehicleIds: Set<String>.of(favorites)),
    );
  }

  void updateVerificationItems(List<VerificationItem> items) {
    final user = _currentUser;
    if (user == null) return;
    final progress = items
        .where((VerificationItem item) => item.isComplete)
        .fold<int>(
          0,
          (int value, VerificationItem item) => value + item.progressWeight,
        )
        .clamp(0, 100);
    final requiredItemsComplete = items
        .where((VerificationItem item) => item.progressWeight > 0)
        .every((VerificationItem item) => item.isComplete);
    setCurrentUser(
      user.copyWith(
        verificationItems: List<VerificationItem>.unmodifiable(items),
        verificationProgress: progress,
        driverStatus: requiredItemsComplete
            ? DriverStatus.verified
            : DriverStatus.verificationRequired,
        trustLevel: requiredItemsComplete
            ? TrustLevel.trusted
            : TrustLevel.standard,
      ),
    );
  }

  void addBooking(Booking booking) {
    _bookings.add(booking);
    _bookingController.add(bookings);
  }

  Booking? bookingById(String id) {
    for (final booking in _bookings) {
      if (booking.id == id) return booking;
    }
    return null;
  }

  Booking? bookingByIdempotencyKey(String key) {
    for (final booking in _bookings) {
      if (booking.idempotencyKey == key) return booking;
    }
    return null;
  }

  void replaceBooking(Booking booking) {
    final index = _bookings.indexWhere((Booking item) => item.id == booking.id);
    if (index < 0) return;
    _bookings[index] = booking;
    _bookingController.add(bookings);
  }

  void notifyBookingsChanged() {
    _bookingController.add(bookings);
  }

  PaymentTransaction? transactionByIdempotencyKey(String key) {
    for (final transaction in _transactions) {
      if (transaction.idempotencyKey == key) return transaction;
    }
    return null;
  }

  PaymentTransaction? successfulTransactionForBooking(String bookingId) {
    for (final transaction in _transactions.reversed) {
      if (transaction.bookingId == bookingId &&
          transaction.status == PaymentStatus.succeeded) {
        return transaction;
      }
    }
    return null;
  }

  void addTransaction(PaymentTransaction transaction) {
    _transactions.add(transaction);
  }

  void addAvailabilityBlock(VehicleAvailabilityWindow block) {
    _availabilityBlocks.add(block);
  }

  void removeAvailabilityBlock(String blockId) {
    _availabilityBlocks.removeWhere((block) => block.id == blockId);
  }

  void addDamageReport(DamageReport report) {
    _damageReports.add(report);
  }

  void addKnownDamage(VehicleDamage damage) {
    _knownDamages.add(damage);
  }

  void addRentalExtension(RentalExtension extension) {
    _rentalExtensions.add(extension);
  }

  void replaceNotificationsForBooking(
    String bookingId,
    List<ScheduledRentalNotification> notifications,
  ) {
    _notifications.removeWhere(
      (notification) => notification.bookingId == bookingId,
    );
    _notifications.addAll(notifications);
  }

  void setActiveRental(Rental? rental) {
    _activeRental = rental;
    _rentalController.add(rental);
  }

  Future<void> dispose() async {
    _operationTails.clear();
    await Future.wait(<Future<void>>[
      _userController.close(),
      _bookingController.close(),
      _verificationController.close(),
      _rentalController.close(),
    ]);
  }
}
