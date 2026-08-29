export type ValidationResult =
  | { valid: true }
  | { valid: false; errors: string[] };

export type AvailabilityBlockInput = {
  vehicleId: string;
  startAt: string;
  endAt: string;
  status: 'MAINTENANCE' | 'BUSINESS_BLOCK' | 'OFFLINE';
  reason: string;
};

export type PricingRuleInput = {
  perMinuteMinor: number;
  hourlyMinor: number;
  dailyMinor: number;
  weeklyMinor: number;
  includedKm: number;
  extraKmPriceMinor: number;
  depositMinor: number;
};

export type ZoneInput = {
  name: string;
  capacity: number;
  pickupAllowed: boolean;
  dropoffAllowed: boolean;
  coordinates: ReadonlyArray<readonly [number, number]>;
};

function result(errors: string[]): ValidationResult {
  return errors.length === 0 ? { valid: true } : { valid: false, errors };
}

export function validateAvailabilityBlock(
  input: AvailabilityBlockInput,
): ValidationResult {
  const errors: string[] = [];
  const start = Date.parse(input.startAt);
  const end = Date.parse(input.endAt);
  if (!input.vehicleId.trim()) errors.push('Araç kimliği zorunludur.');
  if (!Number.isFinite(start) || !Number.isFinite(end) || end <= start) {
    errors.push('Müsaitlik aralığı geçersizdir.');
  }
  if (input.reason.trim().length < 3 || input.reason.trim().length > 240) {
    errors.push('Açıklama 3–240 karakter olmalıdır.');
  }
  return result(errors);
}

export function validatePricingRule(input: PricingRuleInput): ValidationResult {
  const errors: string[] = [];
  const prices = [
    input.perMinuteMinor,
    input.hourlyMinor,
    input.dailyMinor,
    input.weeklyMinor,
    input.extraKmPriceMinor,
  ];
  if (prices.some((value) => !Number.isInteger(value) || value <= 0)) {
    errors.push('Fiyat alanları pozitif kuruş değeri olmalıdır.');
  }
  if (!Number.isInteger(input.includedKm) || input.includedKm < 0) {
    errors.push('Dahil kilometre negatif olamaz.');
  }
  if (!Number.isInteger(input.depositMinor) || input.depositMinor < 0) {
    errors.push('Provizyon negatif olamaz.');
  }
  if (input.weeklyMinor > input.dailyMinor * 7) {
    errors.push('Haftalık fiyat yedi günlük toplamı aşamaz.');
  }
  return result(errors);
}

export function validateZone(input: ZoneInput): ValidationResult {
  const errors: string[] = [];
  if (input.name.trim().length < 2 || input.name.trim().length > 120) {
    errors.push('Bölge adı 2–120 karakter olmalıdır.');
  }
  if (!Number.isInteger(input.capacity) || input.capacity < 0) {
    errors.push('Kapasite negatif olamaz.');
  }
  if (!input.pickupAllowed && !input.dropoffAllowed) {
    errors.push('Bölge pickup veya drop-off işlemlerinden birine açık olmalıdır.');
  }
  if (input.coordinates.length < 4) {
    errors.push('Polygon en az dört koordinat içermelidir.');
  } else {
    const [firstLng, firstLat] = input.coordinates[0];
    const [lastLng, lastLat] = input.coordinates.at(-1) ?? [];
    if (firstLng !== lastLng || firstLat !== lastLat) {
      errors.push('Polygon kapalı olmalıdır.');
    }
  }
  if (
    input.coordinates.some(
      ([longitude, latitude]) =>
        longitude < -180 ||
        longitude > 180 ||
        latitude < -90 ||
        latitude > 90,
    )
  ) {
    errors.push('Polygon koordinatları geçersizdir.');
  }
  return result(errors);
}
