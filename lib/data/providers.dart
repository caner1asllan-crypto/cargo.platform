import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mock/mock_backend_state.dart';
import 'models/booking.dart';
import 'models/cargo_zone.dart';
import 'models/demo_settings.dart';
import 'models/directions.dart';
import 'models/enums.dart';
import 'models/geo_point.dart';
import 'models/payment.dart';
import 'models/pricing.dart';
import 'models/rental_engine.dart';
import 'models/rental.dart';
import 'models/user_profile.dart';
import 'models/vehicle.dart';
import 'models/vehicle_availability.dart';
import 'models/vehicle_damage.dart';
import 'models/vehicle_provider.dart';
import 'models/verification.dart';
import 'models/wallet.dart';
import 'repositories/auth_repository.dart';
import 'repositories/booking_repository.dart';
import 'repositories/availability_repository.dart';
import 'repositories/damage_repository.dart';
import 'repositories/mock/mock_auth_repository.dart';
import 'repositories/mock/mock_availability_repository.dart';
import 'repositories/mock/mock_booking_repository.dart';
import 'repositories/mock/mock_damage_repository.dart';
import 'repositories/mock/mock_payment_repository.dart';
import 'repositories/mock/mock_pricing_repository.dart';
import 'repositories/mock/mock_provider_repository.dart';
import 'repositories/mock/mock_rental_engine_config_repository.dart';
import 'repositories/mock/mock_rental_repository.dart';
import 'repositories/mock/mock_vehicle_repository.dart';
import 'repositories/mock/mock_verification_repository.dart';
import 'repositories/mock/mock_wallet_repository.dart';
import 'repositories/mock/mock_zone_repository.dart';
import 'repositories/payment_repository.dart';
import 'repositories/pricing_repository.dart';
import 'repositories/provider_repository.dart';
import 'repositories/rental_engine_config_repository.dart';
import 'repositories/rental_repository.dart';
import 'repositories/vehicle_repository.dart';
import 'repositories/verification_repository.dart';
import 'repositories/wallet_repository.dart';
import 'repositories/zone_repository.dart';
import 'services/directions_provider.dart';
import 'services/mock/mock_directions_provider.dart';
import 'services/mock/mock_rental_notification_service.dart';
import 'services/mock/mock_vehicle_access_service.dart';
import 'services/mock/mock_vehicle_connectivity_provider.dart';
import 'services/mock/mock_vehicle_location_service.dart';
import 'services/mock/mock_vehicle_telemetry_service.dart';
import 'services/rental_notification_service.dart';
import 'services/vehicle_access_service.dart';
import 'services/vehicle_connectivity_provider.dart';
import 'services/vehicle_location_service.dart';
import 'services/vehicle_telemetry_service.dart';

final mockBackendStateProvider = Provider<MockBackendState>((Ref ref) {
  final backend = MockBackendState();
  ref.onDispose(() {
    backend.dispose();
  });
  return backend;
});

final demoModeProvider =
    StateNotifierProvider<DemoModeController, DemoSettings>((Ref ref) {
      return DemoModeController(ref.watch(mockBackendStateProvider));
    });

/// Compatibility alias for feature code that names the demo control surface.
final demoControllerProvider = demoModeProvider;

final vehicleRepositoryProvider = Provider<VehicleRepository>((Ref ref) {
  return MockVehicleRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 180),
  );
});

final providerRepositoryProvider = Provider<ProviderRepository>((Ref ref) {
  return const MockProviderRepository();
});

final authRepositoryProvider = Provider<AuthRepository>((Ref ref) {
  return MockAuthRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 220),
  );
});

final verificationRepositoryProvider = Provider<VerificationRepository>((
  Ref ref,
) {
  return MockVerificationRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 220),
  );
});

final pricingRepositoryProvider = Provider<PricingRepository>((Ref ref) {
  return MockPricingRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 120),
  );
});

final bookingRepositoryProvider = Provider<BookingRepository>((Ref ref) {
  return MockBookingRepository(
    backend: ref.watch(mockBackendStateProvider),
    pricingRepository: ref.watch(pricingRepositoryProvider),
    latency: const Duration(milliseconds: 220),
  );
});

final paymentRepositoryProvider = Provider<PaymentRepository>((Ref ref) {
  return MockPaymentRepository(
    backend: ref.watch(mockBackendStateProvider),
    bookingRepository: ref.watch(bookingRepositoryProvider),
    latency: const Duration(milliseconds: 500),
  );
});

final rentalRepositoryProvider = Provider<RentalRepository>((Ref ref) {
  return MockRentalRepository(
    backend: ref.watch(mockBackendStateProvider),
    pricingRepository: ref.watch(pricingRepositoryProvider),
    zoneRepository: ref.watch(zoneRepositoryProvider),
    latency: const Duration(milliseconds: 220),
  );
});

final rentalEngineConfigRepositoryProvider =
    Provider<RentalEngineConfigRepository>((Ref ref) {
      return MockRentalEngineConfigRepository(
        backend: ref.watch(mockBackendStateProvider),
      );
    });

final availabilityRepositoryProvider = Provider<AvailabilityRepository>((
  Ref ref,
) {
  return MockAvailabilityRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 100),
  );
});

final damageRepositoryProvider = Provider<DamageRepository>((Ref ref) {
  return MockDamageRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 100),
  );
});

final zoneRepositoryProvider = Provider<ZoneRepository>((Ref ref) {
  return MockZoneRepository(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 80),
  );
});

final directionsProvider = Provider<DirectionsProvider>((Ref ref) {
  return const MockDirectionsProvider(latency: Duration(milliseconds: 80));
});

final rentalNotificationServiceProvider = Provider<RentalNotificationService>((
  Ref ref,
) {
  return MockRentalNotificationService(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 40),
  );
});

final walletRepositoryProvider = Provider<WalletRepository>((Ref ref) {
  return MockWalletRepository(latency: const Duration(milliseconds: 160));
});

final vehicleLocationServiceProvider = Provider<VehicleLocationService>((
  Ref ref,
) {
  return MockVehicleLocationService(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 100),
  );
});

final vehicleConnectivityProvider = Provider<VehicleConnectivityProvider>((
  Ref ref,
) {
  return MockVehicleConnectivityProvider(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 450),
  );
});

final vehicleTelemetryServiceProvider = Provider<VehicleTelemetryService>((
  Ref ref,
) {
  return MockVehicleTelemetryService(
    backend: ref.watch(mockBackendStateProvider),
    latency: const Duration(milliseconds: 100),
  );
});

final vehicleAccessServiceProvider = Provider<VehicleAccessService>((Ref ref) {
  final service = MockVehicleAccessService(
    connectivityProvider: ref.watch(vehicleConnectivityProvider),
    commandLatency: const Duration(milliseconds: 350),
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

final currentUserProvider = StreamProvider<UserProfile?>((Ref ref) {
  return ref.watch(authRepositoryProvider).watchCurrentUser();
});

/// Map filters live outside the map widget so repository queries remain the
/// single source of truth and future API implementations can apply them server-side.
final vehicleFilterProvider = StateProvider<VehicleFilter>((Ref ref) {
  return const VehicleFilter();
});

final vehiclesProvider = FutureProvider<List<Vehicle>>((Ref ref) {
  ref.watch(demoModeProvider);
  final filter = ref.watch(vehicleFilterProvider);
  return ref.watch(vehicleRepositoryProvider).getVehicles(filter: filter);
});

/// Live positions are deliberately separate from vehicle catalogue metadata.
/// Replacing [vehicleLocationServiceProvider] with an Arvento/OEM adapter will
/// therefore move map markers without changing the map widget.
final vehiclePositionsProvider = StreamProvider<List<VehiclePosition>>((
  Ref ref,
) {
  return ref.watch(vehicleLocationServiceProvider).watchPositions();
});

final mapVehiclesProvider = Provider<AsyncValue<List<Vehicle>>>((Ref ref) {
  final positions =
      ref.watch(vehiclePositionsProvider).asData?.value ??
      const <VehiclePosition>[];
  final positionsByVehicleId = <String, VehiclePosition>{
    for (final position in positions) position.vehicleId: position,
  };

  return ref.watch(vehiclesProvider).whenData((vehicles) {
    return List<Vehicle>.unmodifiable(
      vehicles.map((vehicle) {
        final livePosition = positionsByVehicleId[vehicle.id]?.position;
        if (livePosition == null) return vehicle;
        return vehicle.copyWith(
          latitude: livePosition.latitude,
          longitude: livePosition.longitude,
        );
      }),
    );
  });
});

final vehicleByIdProvider = FutureProvider.family<Vehicle?, String>((
  Ref ref,
  String id,
) {
  ref.watch(demoModeProvider);
  return ref.watch(vehicleRepositoryProvider).getVehicleById(id);
});

final favoriteVehiclesProvider = FutureProvider<List<Vehicle>>((Ref ref) {
  ref.watch(currentUserProvider);
  return ref.watch(vehicleRepositoryProvider).getFavoriteVehicles();
});

final vehicleProviderCompanyProvider =
    FutureProvider.family<VehicleProviderCompany?, String>((
      Ref ref,
      String id,
    ) {
      return ref.watch(providerRepositoryProvider).getProviderById(id);
    });

final verificationItemsProvider =
    StreamProvider.family<List<VerificationItem>, String>((
      Ref ref,
      String userId,
    ) {
      return ref
          .watch(verificationRepositoryProvider)
          .watchVerificationItems(userId);
    });

final pricingPackagesProvider =
    FutureProvider.family<List<PricingPackage>, String>((
      Ref ref,
      String vehicleId,
    ) {
      return ref.watch(pricingRepositoryProvider).getPackages(vehicleId);
    });

final vehiclePricingPlanProvider =
    FutureProvider.family<VehiclePricingPlan, String>((Ref ref, vehicleId) {
      return ref.watch(pricingRepositoryProvider).getPricingPlan(vehicleId);
    });

class RentalRangeQuoteProviderRequest {
  const RentalRangeQuoteProviderRequest({
    required this.vehicleId,
    required this.startAt,
    required this.endAt,
    required this.reservationType,
  });

  final String vehicleId;
  final DateTime startAt;
  final DateTime endAt;
  final ReservationType reservationType;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RentalRangeQuoteProviderRequest &&
          vehicleId == other.vehicleId &&
          startAt == other.startAt &&
          endAt == other.endAt &&
          reservationType == other.reservationType;

  @override
  int get hashCode => Object.hash(vehicleId, startAt, endAt, reservationType);
}

final rentalRangeQuoteProvider =
    FutureProvider.family<RentalRangeQuote, RentalRangeQuoteProviderRequest>((
      Ref ref,
      request,
    ) {
      return ref
          .watch(pricingRepositoryProvider)
          .getRangeQuote(
            RentalQuoteRequest(
              vehicleId: request.vehicleId,
              startAt: request.startAt,
              endAt: request.endAt,
              reservationType: request.reservationType,
            ),
          );
    });

final rentalEngineConfigProvider = FutureProvider((Ref ref) {
  return ref.watch(rentalEngineConfigRepositoryProvider).getConfig();
});

final vehicleDamagesProvider =
    FutureProvider.family<List<VehicleDamage>, String>((Ref ref, vehicleId) {
      return ref.watch(damageRepositoryProvider).getVehicleDamages(vehicleId);
    });

class VehicleAvailabilityRequest {
  const VehicleAvailabilityRequest({
    required this.vehicleId,
    required this.from,
    required this.to,
  });

  final String vehicleId;
  final DateTime from;
  final DateTime to;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VehicleAvailabilityRequest &&
          vehicleId == other.vehicleId &&
          from == other.from &&
          to == other.to;

  @override
  int get hashCode => Object.hash(vehicleId, from, to);
}

final vehicleAvailabilityProvider =
    FutureProvider.family<
      List<VehicleAvailabilityWindow>,
      VehicleAvailabilityRequest
    >((Ref ref, request) {
      return ref
          .watch(availabilityRepositoryProvider)
          .getAvailability(
            request.vehicleId,
            from: request.from,
            to: request.to,
          );
    });

final cargoZonesProvider = FutureProvider<List<CargoZone>>((Ref ref) {
  return ref.watch(zoneRepositoryProvider).getActiveZones();
});

class DirectionsRequest {
  const DirectionsRequest({
    required this.origin,
    required this.destination,
    this.travelMode = DirectionsTravelMode.walking,
  });

  final GeoPoint origin;
  final GeoPoint destination;
  final DirectionsTravelMode travelMode;
}

final directionsRouteProvider =
    FutureProvider.family<DirectionsRoute, DirectionsRequest>((
      Ref ref,
      request,
    ) {
      return ref
          .watch(directionsProvider)
          .getRoute(
            origin: request.origin,
            destination: request.destination,
            travelMode: request.travelMode,
          );
    });

class PricingQuoteRequest {
  const PricingQuoteRequest({required this.vehicleId, required this.packageId});

  final String vehicleId;
  final String packageId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PricingQuoteRequest &&
          vehicleId == other.vehicleId &&
          packageId == other.packageId;

  @override
  int get hashCode => Object.hash(vehicleId, packageId);
}

final pricingQuoteProvider =
    FutureProvider.family<PricingQuote, PricingQuoteRequest>((
      Ref ref,
      request,
    ) {
      return ref
          .watch(pricingRepositoryProvider)
          .getQuote(request.vehicleId, request.packageId);
    });

final bookingsProvider = StreamProvider<List<Booking>>((Ref ref) {
  return ref.watch(bookingRepositoryProvider).watchBookings();
});

final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((Ref ref) {
  return ref.watch(paymentRepositoryProvider).getPaymentMethods();
});

final paymentTransactionsProvider = FutureProvider<List<PaymentTransaction>>((
  Ref ref,
) {
  return ref.watch(paymentRepositoryProvider).getTransactions();
});

final walletSummaryProvider = FutureProvider<WalletSummary>((Ref ref) {
  return ref.watch(walletRepositoryProvider).getWalletSummary();
});

final activeRentalProvider = StreamProvider<Rental?>((Ref ref) {
  return ref.watch(rentalRepositoryProvider).watchActiveRental();
});

class DemoModeController extends StateNotifier<DemoSettings> {
  DemoModeController(this._backend) : super(_backend.settings);

  final MockBackendState _backend;

  void setUserVerified(bool value) {
    _update(state.copyWith(userIsVerified: value));
  }

  void setPaymentSucceeds(bool value) {
    _update(state.copyWith(paymentSucceeds: value));
  }

  void setUnlockSucceeds(bool value) {
    _update(state.copyWith(unlockSucceeds: value));
  }

  void setVehicleStatus(String vehicleId, VehicleStatus? status) {
    final overrides = Map<String, VehicleStatus>.of(
      state.vehicleStatusOverrides,
    );
    if (status == null) {
      overrides.remove(vehicleId);
    } else {
      overrides[vehicleId] = status;
    }
    _update(state.copyWith(vehicleStatusOverrides: overrides));
  }

  void reset() => _update(const DemoSettings());

  void _update(DemoSettings settings) {
    state = settings;
    _backend.applyDemoSettings(settings);
  }
}
