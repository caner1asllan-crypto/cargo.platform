import 'dart:math' as math;

import '../../data_exception.dart';
import '../../mock/mock_backend_state.dart';
import '../../mock/mock_data.dart';
import '../../models/enums.dart';
import '../../models/pricing.dart';
import '../../models/vehicle.dart';
import '../pricing_repository.dart';

class MockPricingRepository implements PricingRepository {
  MockPricingRepository({required this.backend, this.latency = Duration.zero});

  final MockBackendState backend;
  final Duration latency;

  @override
  Future<List<PricingPackage>> getPackages(String vehicleId) async {
    await _wait();
    final vehicle = _vehicle(vehicleId);
    return <PricingPackage>[
      PricingPackage(
        id: '$vehicleId-1h',
        vehicleId: vehicleId,
        duration: PricingDuration.oneHour,
        price: vehicle.hourlyPrice,
      ),
      PricingPackage(
        id: '$vehicleId-3h',
        vehicleId: vehicleId,
        duration: PricingDuration.threeHours,
        price: vehicle.threeHourPrice,
        isRecommended: true,
      ),
      PricingPackage(
        id: '$vehicleId-6h',
        vehicleId: vehicleId,
        duration: PricingDuration.sixHours,
        price: vehicle.sixHourPrice,
      ),
      PricingPackage(
        id: '$vehicleId-24h',
        vehicleId: vehicleId,
        duration: PricingDuration.twentyFourHours,
        price: vehicle.dailyPrice,
      ),
    ];
  }

  @override
  Future<PricingQuote> getQuote(String vehicleId, String packageId) async {
    final packages = await getPackages(vehicleId);
    final selected = packages.where(
      (PricingPackage item) => item.id == packageId,
    );
    if (selected.isEmpty) {
      throw const DataException(
        'Fiyat paketi bulunamadı.',
        code: 'package_not_found',
      );
    }
    final pricingPackage = selected.first;
    const serviceFee = 39;
    final tax = ((pricingPackage.price + serviceFee) * .20).round();
    return PricingQuote(
      vehicleId: vehicleId,
      pricingPackage: pricingPackage,
      breakdown: PriceBreakdown(
        packagePrice: pricingPackage.price,
        serviceFee: serviceFee,
        tax: tax,
        total: pricingPackage.price + serviceFee + tax,
      ),
      validUntil: backend.now().add(const Duration(minutes: 10)),
    );
  }

  @override
  Future<VehiclePricingPlan> getPricingPlan(String vehicleId) async {
    await _wait();
    final vehicle = _vehicle(vehicleId);
    return VehiclePricingPlan(
      vehicleId: vehicleId,
      perMinute: (vehicle.hourlyPrice / 60).ceil(),
      hourly: vehicle.hourlyPrice,
      threeHour: vehicle.threeHourPrice,
      sixHour: vehicle.sixHourPrice,
      twelveHour: math.min(vehicle.sixHourPrice * 2, vehicle.dailyPrice),
      daily: vehicle.dailyPrice,
      weekly: vehicle.dailyPrice * 6,
      includedKm: 100,
      extraKmPrice: 8,
    );
  }

  @override
  Future<RentalRangeQuote> getRangeQuote(RentalQuoteRequest request) async {
    final duration = request.duration;
    final config = backend.rentalEngineConfig;
    if (duration < config.minimumRental || duration > config.maximumRental) {
      throw const DataException(
        'Kiralama süresi izin verilen aralığın dışında.',
        code: 'invalid_rental_duration',
      );
    }

    final plan = await getPricingPlan(request.vehicleId);
    final durationMinutes = (duration.inSeconds / 60).ceil();
    final packagePrice = _minimumCoveringPrice(plan, durationMinutes);
    final discountedSubtotal = math.max(
      0,
      packagePrice + plan.serviceFee + plan.reservationFee - plan.discount,
    );
    final tax = (discountedSubtotal * plan.taxRate).round();
    final includedDays = math.max(1, (durationMinutes / 1440).ceil());
    return RentalRangeQuote(
      request: request,
      pricingPlan: plan,
      breakdown: PriceBreakdown(
        packagePrice: packagePrice,
        serviceFee: plan.serviceFee,
        reservationFee: plan.reservationFee,
        discount: plan.discount,
        deposit: plan.deposit,
        tax: tax,
        total: discountedSubtotal + tax,
        includedKm: plan.includedKm * includedDays,
        extraKmPrice: plan.extraKmPrice,
        currencyCode: plan.currencyCode,
        isDemoPrice: plan.isDemoPrice,
      ),
      validUntil: backend.now().add(const Duration(minutes: 10)),
      appliedRateLabel: 'En uygun CarGo paket kombinasyonu',
    );
  }

  int _minimumCoveringPrice(VehiclePricingPlan plan, int targetMinutes) {
    final packages = <(int, int)>[
      (1, plan.perMinute),
      (60, plan.hourly),
      (180, plan.threeHour),
      (360, plan.sixHour),
      (720, plan.twelveHour),
      (1440, plan.daily),
      (10080, plan.weekly),
    ];
    final maximumUnit = packages.last.$1;
    final limit = targetMinutes + maximumUnit;
    const unreachable = 1 << 60;
    final prices = List<int>.filled(limit + 1, unreachable);
    prices[0] = 0;
    for (var minute = 0; minute <= limit; minute++) {
      final current = prices[minute];
      if (current == unreachable) continue;
      for (final package in packages) {
        final next = minute + package.$1;
        if (next > limit) continue;
        prices[next] = math.min(prices[next], current + package.$2);
      }
    }
    var best = unreachable;
    for (var minute = targetMinutes; minute <= limit; minute++) {
      best = math.min(best, prices[minute]);
    }
    return best;
  }

  Vehicle _vehicle(String id) {
    for (final vehicle in MockData.vehicles) {
      if (vehicle.id == id) return vehicle;
    }
    throw const DataException('Araç bulunamadı.', code: 'vehicle_not_found');
  }

  Future<void> _wait() => Future<void>.delayed(latency);
}
