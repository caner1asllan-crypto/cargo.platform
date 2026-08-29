import '../models/pricing.dart';

abstract interface class PricingRepository {
  Future<List<PricingPackage>> getPackages(String vehicleId);
  Future<PricingQuote> getQuote(String vehicleId, String packageId);
  Future<VehiclePricingPlan> getPricingPlan(String vehicleId);
  Future<RentalRangeQuote> getRangeQuote(RentalQuoteRequest request);
}
