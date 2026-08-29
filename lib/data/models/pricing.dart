import 'enums.dart';
import 'rental_engine.dart';

class PricingPackage {
  const PricingPackage({
    required this.id,
    required this.vehicleId,
    required this.duration,
    required this.price,
    this.isRecommended = false,
    this.isDemoPrice = true,
  }) : assert(price >= 0);

  final String id;
  final String vehicleId;
  final PricingDuration duration;
  final int price;
  final bool isRecommended;

  /// Prevents demo prices from being mistaken for live commercial prices.
  final bool isDemoPrice;

  String get title => duration.label;
  Duration get actualDuration => duration.duration;
}

class PriceBreakdown {
  const PriceBreakdown({
    required this.packagePrice,
    required this.serviceFee,
    required this.tax,
    required this.total,
    this.reservationFee = 0,
    this.discount = 0,
    this.deposit = 0,
    this.includedKm = 0,
    this.extraKmPrice = 0,
    this.currencyCode = 'TRY',
    this.isDemoPrice = true,
  }) : assert(packagePrice >= 0),
       assert(serviceFee >= 0),
       assert(tax >= 0),
       assert(total >= 0),
       assert(reservationFee >= 0),
       assert(discount >= 0),
       assert(deposit >= 0),
       assert(includedKm >= 0),
       assert(extraKmPrice >= 0);

  final int packagePrice;
  final int serviceFee;
  final int tax;
  final int total;
  final int reservationFee;
  final int discount;

  /// Authorization amount; intentionally excluded from [total].
  final int deposit;
  final int includedKm;
  final int extraKmPrice;
  final String currencyCode;
  final bool isDemoPrice;
}

class PricingQuote {
  const PricingQuote({
    required this.vehicleId,
    required this.pricingPackage,
    required this.breakdown,
    required this.validUntil,
  });

  final String vehicleId;
  final PricingPackage pricingPackage;
  final PriceBreakdown breakdown;
  final DateTime validUntil;
}

class VehiclePricingPlan {
  const VehiclePricingPlan({
    required this.vehicleId,
    required this.perMinute,
    required this.hourly,
    required this.threeHour,
    required this.sixHour,
    required this.twelveHour,
    required this.daily,
    required this.weekly,
    required this.includedKm,
    required this.extraKmPrice,
    this.serviceFee = 39,
    this.reservationFee = 0,
    this.deposit = 750,
    this.discount = 0,
    this.taxRate = .20,
    this.currencyCode = 'TRY',
    this.isDemoPrice = true,
  }) : assert(perMinute >= 0),
       assert(hourly >= 0),
       assert(threeHour >= 0),
       assert(sixHour >= 0),
       assert(twelveHour >= 0),
       assert(daily >= 0),
       assert(weekly >= 0),
       assert(includedKm >= 0),
       assert(extraKmPrice >= 0),
       assert(serviceFee >= 0),
       assert(reservationFee >= 0),
       assert(deposit >= 0),
       assert(discount >= 0),
       assert(taxRate >= 0);

  final String vehicleId;
  final int perMinute;
  final int hourly;
  final int threeHour;
  final int sixHour;
  final int twelveHour;
  final int daily;
  final int weekly;
  final int includedKm;
  final int extraKmPrice;
  final int serviceFee;
  final int reservationFee;
  final int deposit;
  final int discount;
  final double taxRate;
  final String currencyCode;
  final bool isDemoPrice;
}

class RentalQuoteRequest {
  const RentalQuoteRequest({
    required this.vehicleId,
    required this.startAt,
    required this.endAt,
    this.reservationType = ReservationType.scheduled,
  });

  final String vehicleId;
  final DateTime startAt;
  final DateTime endAt;
  final ReservationType reservationType;

  Duration get duration => endAt.difference(startAt);
}

class RentalRangeQuote {
  const RentalRangeQuote({
    required this.request,
    required this.pricingPlan,
    required this.breakdown,
    required this.validUntil,
    required this.appliedRateLabel,
  });

  final RentalQuoteRequest request;
  final VehiclePricingPlan pricingPlan;
  final PriceBreakdown breakdown;
  final DateTime validUntil;
  final String appliedRateLabel;
}
