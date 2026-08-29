import 'enums.dart';
import 'geo_point.dart';

class VehicleImageGallery {
  const VehicleImageGallery({
    required this.front,
    required this.rear,
    required this.right,
    required this.left,
    required this.frontInterior,
    required this.rearInterior,
    this.dashboard,
    this.trunk,
    this.damageImages = const <String>[],
  });

  final String front;
  final String rear;
  final String right;
  final String left;
  final String frontInterior;
  final String rearInterior;
  final String? dashboard;
  final String? trunk;

  /// Historical damage images stay separate from the customer gallery.
  final List<String> damageImages;

  List<String> get orderedImages => <String>[
    front,
    rear,
    right,
    left,
    frontInterior,
    rearInterior,
    ?dashboard,
    ?trunk,
  ];

  List<String> get allImages => <String>[...orderedImages, ...damageImages];
}

class Vehicle {
  const Vehicle({
    required this.id,
    required this.providerId,
    required this.brand,
    required this.model,
    required this.trim,
    required this.year,
    required this.plate,
    required this.color,
    required this.segment,
    required this.transmission,
    required this.fuelType,
    required this.latitude,
    required this.longitude,
    required this.locationName,
    required this.hourlyPrice,
    required this.threeHourPrice,
    required this.sixHourPrice,
    required this.dailyPrice,
    required this.fuelLevel,
    required this.estimatedRange,
    required this.mileage,
    required this.rating,
    required this.status,
    required this.imageGallery,
    required this.features,
    this.seatCount = 5,
    this.luggageCount = 2,
    this.distanceMeters,
    this.vinOptional,
    this.gpsProviderId,
    this.keylessAvailable = false,
    this.createdAt,
    this.updatedAt,
  }) : assert(year >= 2000),
       assert(hourlyPrice >= 0),
       assert(threeHourPrice >= 0),
       assert(sixHourPrice >= 0),
       assert(dailyPrice >= 0),
       assert(fuelLevel >= 0 && fuelLevel <= 100),
       assert(rating >= 0 && rating <= 5);

  final String id;
  final String providerId;
  final String brand;
  final String model;
  final String trim;
  final int year;
  final String plate;
  final String color;
  final VehicleSegment segment;
  final Transmission transmission;
  final FuelType fuelType;
  final double latitude;
  final double longitude;
  final String locationName;

  /// Demo Turkish lira amount. The backend will replace this with money DTOs.
  final int hourlyPrice;
  final int threeHourPrice;
  final int sixHourPrice;
  final int dailyPrice;
  final int fuelLevel;
  final int estimatedRange;
  final int mileage;
  final double rating;
  final VehicleStatus status;
  final VehicleImageGallery imageGallery;
  final Set<VehicleFeature> features;
  final int seatCount;
  final int luggageCount;
  final int? distanceMeters;

  /// Sensitive VIN values must be encrypted at rest by the backend.
  final String? vinOptional;
  final String? gpsProviderId;
  final bool keylessAvailable;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  GeoPoint get position => GeoPoint(latitude: latitude, longitude: longitude);
  String get displayName => '$brand $model';
  String get displayNameWithTrim => '$brand $model $trim';
  bool get isMapVisible => status == VehicleStatus.available;

  Vehicle copyWith({
    VehicleStatus? status,
    int? distanceMeters,
    double? latitude,
    double? longitude,
  }) => Vehicle(
    id: id,
    providerId: providerId,
    brand: brand,
    model: model,
    trim: trim,
    year: year,
    plate: plate,
    color: color,
    segment: segment,
    transmission: transmission,
    fuelType: fuelType,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    locationName: locationName,
    hourlyPrice: hourlyPrice,
    threeHourPrice: threeHourPrice,
    sixHourPrice: sixHourPrice,
    dailyPrice: dailyPrice,
    fuelLevel: fuelLevel,
    estimatedRange: estimatedRange,
    mileage: mileage,
    rating: rating,
    status: status ?? this.status,
    imageGallery: imageGallery,
    features: features,
    seatCount: seatCount,
    luggageCount: luggageCount,
    distanceMeters: distanceMeters ?? this.distanceMeters,
    vinOptional: vinOptional,
    gpsProviderId: gpsProviderId,
    keylessAvailable: keylessAvailable,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

class VehicleFilter {
  const VehicleFilter({
    this.transmissions = const <Transmission>{},
    this.segments = const <VehicleSegment>{},
    this.fuelTypes = const <FuelType>{},
    this.requiredFeatures = const <VehicleFeature>{},
    this.minimumHourlyPrice,
    this.maximumHourlyPrice,
    this.statuses = const <VehicleStatus>{VehicleStatus.available},
  });

  final Set<Transmission> transmissions;
  final Set<VehicleSegment> segments;
  final Set<FuelType> fuelTypes;
  final Set<VehicleFeature> requiredFeatures;
  final int? minimumHourlyPrice;
  final int? maximumHourlyPrice;
  final Set<VehicleStatus> statuses;

  bool matches(Vehicle vehicle) {
    if (statuses.isNotEmpty && !statuses.contains(vehicle.status)) return false;
    if (transmissions.isNotEmpty &&
        !transmissions.contains(vehicle.transmission)) {
      return false;
    }
    if (segments.isNotEmpty && !segments.contains(vehicle.segment)) {
      return false;
    }
    if (fuelTypes.isNotEmpty && !fuelTypes.contains(vehicle.fuelType)) {
      return false;
    }
    if (!vehicle.features.containsAll(requiredFeatures)) return false;
    if (minimumHourlyPrice != null &&
        vehicle.hourlyPrice < minimumHourlyPrice!) {
      return false;
    }
    if (maximumHourlyPrice != null &&
        vehicle.hourlyPrice > maximumHourlyPrice!) {
      return false;
    }
    return true;
  }
}
