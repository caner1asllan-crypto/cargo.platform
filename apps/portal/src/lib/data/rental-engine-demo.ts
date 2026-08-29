import type {
  AvailabilityDayDTO,
  CargoZoneDTO,
  PricingRuleDTO,
  VehicleDetailDTO,
  VehiclePhotoDTO,
  VehiclePricingDTO,
} from './rental-engine-types.ts';

const gallery: VehiclePhotoDTO[] = [
  ['front', 'Ön', true],
  ['rear', 'Arka', true],
  ['right', 'Sağ', true],
  ['left', 'Sol', true],
  ['frontInterior', 'Ön İç / Kokpit', true],
  ['rearInterior', 'Arka İç', true],
  ['dashboard', 'Dashboard', false],
  ['trunk', 'Bagaj', false],
].map(([kind, label, required], index) => ({
  id: 'photo-' + kind,
  kind: kind as VehiclePhotoDTO['kind'],
  label: String(label),
  required: Boolean(required),
  status: 'ready',
  capturedAt: `2026-08-${String(18 + index).padStart(2, '0')}T10:00:00+03:00`,
}));

function pricing(hourlyAmountMinor: number): VehiclePricingDTO {
  return {
    currencyCode: 'TRY',
    tiers: [
      { key: 'perMinute', label: 'Dakika', amountMinor: 499 },
      { key: 'hourly', label: '1 Saat', amountMinor: hourlyAmountMinor },
      { key: 'threeHour', label: '3 Saat', amountMinor: 59900 },
      { key: 'sixHour', label: '6 Saat', amountMinor: 94900 },
      { key: 'twelveHour', label: '12 Saat', amountMinor: 124900 },
      { key: 'daily', label: '24 Saat', amountMinor: 159000 },
      { key: 'weekly', label: '7 Gün', amountMinor: 899000 },
    ],
    includedKm: 250,
    extraKmPriceMinor: 1190,
    serviceFeeMinor: 6900,
    reservationFeeMinor: 2900,
    depositMinor: 500000,
    discountPercent: 0,
    effectiveFrom: '2026-08-01T00:00:00+03:00',
    source: 'staging-pricing-engine',
  };
}

const common = {
  businessId: 'van-premium-rent',
  color: 'Beyaz',
  transmission: 'Otomatik',
  fuelType: 'Benzin',
  segment: 'Ekonomi',
  estimatedRangeKm: 420,
  mileageKm: 12400,
  location: 'İpekyolu / Van',
  providerName: 'Van Premium Rent a Car',
  keylessAvailable: true,
  photos: gallery,
};

export const demoVehicleDetails: Record<string, VehicleDetailDTO> = {
  'clio-white': {
    ...common,
    id: 'clio-white',
    brand: 'Renault',
    model: 'Clio',
    trim: 'Touch',
    year: 2024,
    plate: '65 CG 001',
    fuelLevel: 78,
    status: 'AVAILABLE',
    pricing: pricing(22900),
    damages: [
      {
        id: 'damage-clio-1',
        area: 'Sağ arka tampon',
        description: 'Yüzeysel çizik, boya bütünlüğü korunuyor.',
        recordedAt: '2026-08-19T14:32:00+03:00',
        photoCount: 2,
        source: 'business',
        status: 'known',
      },
      {
        id: 'damage-clio-2',
        area: 'Sol ön jant',
        description: 'Hafif kaldırım sürtmesi.',
        recordedAt: '2026-08-22T09:10:00+03:00',
        photoCount: 1,
        source: 'return',
        status: 'known',
      },
    ],
  },
  'egea-white': {
    ...common,
    id: 'egea-white',
    brand: 'Fiat',
    model: 'Egea',
    trim: 'Urban',
    year: 2023,
    plate: '65 CG 003',
    fuelLevel: 64,
    status: 'RESERVED',
    pricing: pricing(24900),
    damages: [],
  },
  'corolla-white': {
    ...common,
    id: 'corolla-white',
    brand: 'Toyota',
    model: 'Corolla',
    trim: 'Dream',
    year: 2024,
    plate: '65 CG 010',
    fuelLevel: 51,
    status: 'IN_USE',
    segment: 'Comfort',
    pricing: pricing(31900),
    damages: [],
  },
  'corsa-white': {
    ...common,
    id: 'corsa-white',
    brand: 'Opel',
    model: 'Corsa',
    trim: 'Edition',
    year: 2023,
    plate: '65 CG 007',
    fuelLevel: 39,
    status: 'MAINTENANCE',
    pricing: pricing(23900),
    photos: gallery.map((photo) =>
      photo.kind === 'rearInterior' ? { ...photo, status: 'missing' } : photo,
    ),
    damages: [],
  },
};

export const demoAvailabilityDays: AvailabilityDayDTO[] = [
  {
    isoDate: '2026-08-28',
    weekday: 'Cuma',
    dayLabel: '28 Ağu',
    slots: [
      {
        id: 'availability-1',
        startLabel: '18:00',
        endLabel: '23:59',
        status: 'AVAILABLE',
        source: 'cargo',
        note: '11 araç müsait',
      },
    ],
  },
  {
    isoDate: '2026-08-29',
    weekday: 'Cumartesi',
    dayLabel: '29 Ağu',
    slots: [
      {
        id: 'availability-2',
        startLabel: 'Tüm gün',
        endLabel: '',
        status: 'AVAILABLE',
        source: 'cargo',
        note: '12 araç müsait',
      },
    ],
  },
  {
    isoDate: '2026-08-30',
    weekday: 'Pazar',
    dayLabel: '30 Ağu',
    slots: [
      {
        id: 'availability-3',
        startLabel: '09:00',
        endLabel: '12:30',
        status: 'RESERVED',
        source: 'cargo',
        note: '65 CG 003',
      },
      {
        id: 'availability-4',
        startLabel: '13:00',
        endLabel: '23:59',
        status: 'AVAILABLE',
        source: 'cargo',
        note: 'Rezervasyona açık',
      },
    ],
  },
  {
    isoDate: '2026-08-31',
    weekday: 'Pazartesi',
    dayLabel: '31 Ağu',
    slots: [
      {
        id: 'availability-5',
        startLabel: '12:00',
        endLabel: '18:00',
        status: 'BUSINESS_BLOCK',
        source: 'business',
        note: 'Filo operasyonu',
      },
    ],
  },
  {
    isoDate: '2026-09-01',
    weekday: 'Salı',
    dayLabel: '1 Eyl',
    slots: [
      {
        id: 'availability-6',
        startLabel: 'Tüm gün',
        endLabel: '',
        status: 'AVAILABLE',
        source: 'cargo',
        note: 'Rezervasyona açık',
      },
    ],
  },
  {
    isoDate: '2026-09-02',
    weekday: 'Çarşamba',
    dayLabel: '2 Eyl',
    slots: [
      {
        id: 'availability-7',
        startLabel: '08:30',
        endLabel: '11:00',
        status: 'MAINTENANCE',
        source: 'maintenance',
        note: 'Periyodik bakım',
      },
    ],
  },
  {
    isoDate: '2026-09-03',
    weekday: 'Perşembe',
    dayLabel: '3 Eyl',
    slots: [
      {
        id: 'availability-8',
        startLabel: 'Tüm gün',
        endLabel: '',
        status: 'AVAILABLE',
        source: 'cargo',
        note: 'Rezervasyona açık',
      },
    ],
  },
];

export const demoZones: CargoZoneDTO[] = [
  ['van-airport', 'Van Ferit Melen Havalimanı', 28, 18],
  ['ipekyolu', 'İpekyolu', 42, 24],
  ['besyol', 'Beşyol', 20, 16],
  ['maras', 'Maraş Caddesi', 16, 14],
  ['van-avm', 'Van AVM', 24, 12],
  ['yyu', 'YYÜ / Tuşba', 30, 20],
  ['iskele', 'İskele', 18, 14],
  ['edremit', 'Edremit', 35, 22],
  ['edremit-sahil', 'Edremit Sahil', 26, 19],
].map(([id, name, capacity, polygonVertexCount], index) => ({
  id: String(id),
  city: 'Van',
  name: String(name),
  pickupAllowed: true,
  dropoffAllowed: true,
  capacity: Number(capacity),
  active: index !== 8,
  operatingHours: index === 0 ? '05:30–00:30' : '7/24',
  extraFeeMinor: index === 0 ? 14900 : 0,
  providerRestrictions: [],
  polygonVertexCount: Number(polygonVertexCount),
}));

export const demoPricingRules: PricingRuleDTO[] = [
  {
    id: 'pricing-rule-van-standard',
    name: 'Van Standart Fiyat Politikası',
    scope: 'Van · tüm ekonomi ve comfort araçlar',
    version: 8,
    status: 'active',
    effectiveFrom: '1 Ağustos 2026',
    summary: '15 dk pickup · %15 komisyon · dinamik fiyat kapalı',
    updatedBy: 'cargoAdmin · Operasyon',
  },
  {
    id: 'pricing-rule-airport',
    name: 'Havalimanı Hizmet Bedeli',
    scope: 'Van Ferit Melen Havalimanı',
    version: 3,
    status: 'active',
    effectiveFrom: '15 Ağustos 2026',
    summary: '₺149 bölge hizmet bedeli',
    updatedBy: 'cargoAdmin · Finans',
  },
  {
    id: 'pricing-rule-autumn',
    name: 'Sonbahar Dönemi',
    scope: 'Van · 24 saat ve üzeri',
    version: 1,
    status: 'scheduled',
    effectiveFrom: '1 Eylül 2026',
    summary: 'Günlük ve haftalık paketlerde %6 promosyon tavanı',
    updatedBy: 'cargoAdmin · Growth',
  },
];

export function businessVehicleForTenant(
  vehicleId: string,
  businessId: string,
): VehicleDetailDTO | null {
  const vehicle = demoVehicleDetails[vehicleId];
  return vehicle?.businessId === businessId ? vehicle : null;
}
