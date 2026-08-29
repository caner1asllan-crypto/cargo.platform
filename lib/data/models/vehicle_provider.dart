class VehicleProviderCompany {
  const VehicleProviderCompany({
    required this.id,
    required this.name,
    required this.rating,
    required this.reviewCount,
    required this.logoAsset,
    required this.supportPhone,
  });

  final String id;
  final String name;
  final double rating;
  final int reviewCount;
  final String logoAsset;
  final String supportPhone;
}
