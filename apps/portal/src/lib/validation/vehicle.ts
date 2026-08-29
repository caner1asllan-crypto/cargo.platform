const requiredImageSlots = [
  'front',
  'rear',
  'right',
  'left',
  'frontInterior',
  'rearInterior',
] as const;

export type RequiredImageSlot = (typeof requiredImageSlots)[number];

export type VehicleInput = {
  brand: string;
  model: string;
  trim: string;
  year: number;
  plate: string;
  mileage: number;
  hourlyPriceMinor: number;
  threeHourPriceMinor: number;
  sixHourPriceMinor: number;
  dailyPriceMinor: number;
  images: Partial<Record<RequiredImageSlot, UploadMetadata>>;
};

export type UploadMetadata = {
  fileName: string;
  mimeType: string;
  sizeBytes: number;
};

export type ValidationResult =
  | { valid: true }
  | { valid: false; errors: string[] };

const supportedImageTypes = new Set(['image/jpeg', 'image/png', 'image/webp']);
const maximumImageSize = 10 * 1024 * 1024;

export function validateVehicleInput(input: VehicleInput): ValidationResult {
  const errors: string[] = [];
  if (!input.brand.trim() || !input.model.trim() || !input.trim.trim()) {
    errors.push('Marka, model ve paket zorunludur.');
  }
  if (input.year < 2000 || input.year > new Date().getFullYear() + 1) {
    errors.push('Model yılı geçersiz.');
  }
  if (!/^[0-9]{2}\s?[A-ZÇĞİÖŞÜ]{1,3}\s?[0-9]{2,4}$/u.test(input.plate.trim())) {
    errors.push('Plaka formatı geçersiz.');
  }
  if (input.mileage < 0) errors.push('Kilometre negatif olamaz.');
  if (
    [
      input.hourlyPriceMinor,
      input.threeHourPriceMinor,
      input.sixHourPriceMinor,
      input.dailyPriceMinor,
    ].some((price) => !Number.isInteger(price) || price <= 0)
  ) {
    errors.push('Fiyatlar pozitif kuruş değeri olmalıdır.');
  }

  for (const slot of requiredImageSlots) {
    const image = input.images[slot];
    if (!image) {
      errors.push(slot + ' fotoğrafı zorunludur.');
      continue;
    }
    if (!supportedImageTypes.has(image.mimeType)) {
      errors.push(slot + ' fotoğraf türü desteklenmiyor.');
    }
    if (image.sizeBytes <= 0 || image.sizeBytes > maximumImageSize) {
      errors.push(slot + ' fotoğraf boyutu geçersiz.');
    }
  }
  return errors.length === 0 ? { valid: true } : { valid: false, errors };
}

export const vehicleImageRequirements = {
  slots: requiredImageSlots,
  supportedMimeTypes: [...supportedImageTypes],
  maximumSizeBytes: maximumImageSize,
} as const;
