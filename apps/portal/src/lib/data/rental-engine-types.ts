export type AvailabilityStatus =
  | 'AVAILABLE'
  | 'RESERVED'
  | 'IN_USE'
  | 'MAINTENANCE'
  | 'BUSINESS_BLOCK'
  | 'OFFLINE';

export type AvailabilitySlotDTO = {
  id: string;
  startLabel: string;
  endLabel: string;
  status: AvailabilityStatus;
  source: 'cargo' | 'business' | 'maintenance';
  note: string;
};

export type AvailabilityDayDTO = {
  isoDate: string;
  weekday: string;
  dayLabel: string;
  slots: AvailabilitySlotDTO[];
};

export type VehiclePhotoDTO = {
  id: string;
  kind:
    | 'front'
    | 'rear'
    | 'right'
    | 'left'
    | 'frontInterior'
    | 'rearInterior'
    | 'dashboard'
    | 'trunk';
  label: string;
  required: boolean;
  status: 'ready' | 'missing';
  capturedAt: string | null;
};

export type VehicleDamageDTO = {
  id: string;
  area: string;
  description: string;
  recordedAt: string;
  photoCount: number;
  source: 'business' | 'pickup' | 'return';
  status: 'known' | 'underReview' | 'resolved';
};

export type PricingTierDTO = {
  key:
    | 'perMinute'
    | 'hourly'
    | 'threeHour'
    | 'sixHour'
    | 'twelveHour'
    | 'daily'
    | 'weekly';
  label: string;
  amountMinor: number;
};

export type VehiclePricingDTO = {
  currencyCode: 'TRY';
  tiers: PricingTierDTO[];
  includedKm: number;
  extraKmPriceMinor: number;
  serviceFeeMinor: number;
  reservationFeeMinor: number;
  depositMinor: number;
  discountPercent: number;
  effectiveFrom: string;
  source: 'staging-pricing-engine';
};

export type VehicleDetailDTO = {
  id: string;
  businessId: string;
  brand: string;
  model: string;
  trim: string;
  year: number;
  plate: string;
  color: string;
  transmission: string;
  fuelType: string;
  segment: string;
  fuelLevel: number;
  estimatedRangeKm: number;
  mileageKm: number;
  status: AvailabilityStatus;
  location: string;
  providerName: string;
  keylessAvailable: boolean;
  photos: VehiclePhotoDTO[];
  damages: VehicleDamageDTO[];
  pricing: VehiclePricingDTO;
};

export type CargoZoneDTO = {
  id: string;
  city: string;
  name: string;
  pickupAllowed: boolean;
  dropoffAllowed: boolean;
  capacity: number;
  active: boolean;
  operatingHours: string;
  extraFeeMinor: number;
  providerRestrictions: string[];
  polygonVertexCount: number;
};

export type PricingRuleDTO = {
  id: string;
  name: string;
  scope: string;
  version: number;
  status: 'draft' | 'active' | 'scheduled' | 'retired';
  effectiveFrom: string;
  summary: string;
  updatedBy: string;
};
