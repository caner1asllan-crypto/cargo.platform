'use client';

import Link from 'next/link';
import { useState } from 'react';

import {
  validateVehicleInput,
  vehicleImageRequirements,
  type RequiredImageSlot,
  type UploadMetadata,
} from '@/lib/validation/vehicle';

const imageLabels: Record<RequiredImageSlot, string> = {
  front: 'Ön',
  rear: 'Arka',
  right: 'Sağ',
  left: 'Sol',
  frontInterior: 'Ön İç / Kokpit',
  rearInterior: 'Arka İç',
};

function numberValue(formData: FormData, name: string): number {
  return Number(formData.get(name) ?? Number.NaN);
}

function uploadMetadata(
  formData: FormData,
  slot: RequiredImageSlot,
): UploadMetadata | undefined {
  const value = formData.get(slot);
  if (!(value instanceof File) || value.size === 0) return undefined;
  return {
    fileName: value.name,
    mimeType: value.type,
    sizeBytes: value.size,
  };
}

export function VehicleForm() {
  const [errors, setErrors] = useState<string[]>([]);
  const [submitted, setSubmitted] = useState(false);

  function submitVehicle(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSubmitted(false);
    const form = event.currentTarget;
    const formData = new FormData(form);
    const images = Object.fromEntries(
      vehicleImageRequirements.slots
        .map((slot) => [slot, uploadMetadata(formData, slot)] as const)
        .filter((entry): entry is [RequiredImageSlot, UploadMetadata] =>
          entry[1] !== undefined,
        ),
    );

    const result = validateVehicleInput({
      brand: String(formData.get('brand') ?? ''),
      model: String(formData.get('model') ?? ''),
      trim: String(formData.get('trim') ?? ''),
      year: numberValue(formData, 'year'),
      plate: String(formData.get('plate') ?? ''),
      mileage: numberValue(formData, 'mileage'),
      hourlyPriceMinor: Math.round(numberValue(formData, 'hourlyPrice') * 100),
      threeHourPriceMinor: Math.round(numberValue(formData, 'threeHourPrice') * 100),
      sixHourPriceMinor: Math.round(numberValue(formData, 'sixHourPrice') * 100),
      dailyPriceMinor: Math.round(numberValue(formData, 'dailyPrice') * 100),
      images,
    });

    if (!result.valid) {
      setErrors(result.errors);
      return;
    }

    setErrors([]);
    setSubmitted(true);
    form.reset();
  }

  return (
    <form className="form-card" onSubmit={submitVehicle}>
      {errors.length > 0 && (
        <div className="form-errors" role="alert">
          <strong>Araç kaydı tamamlanamadı.</strong>
          <ul>{errors.map((error) => <li key={error}>{error}</li>)}</ul>
        </div>
      )}
      {submitted && (
        <div className="form-success" role="status">
          Araç taslağı doğrulandı. Bu staging sürümünde kayıt backend’e
          gönderilmez; production API ve özel object storage bağlantısı gerekir.
        </div>
      )}

      <fieldset className="form-section">
        <legend>Araç bilgileri</legend>
        <FormField label="Marka" name="brand" required />
        <FormField label="Model" name="model" required />
        <FormField label="Paket" name="trim" required />
        <FormField label="Model yılı" name="year" min="2000" type="number" required />
        <FormField label="Plaka" name="plate" placeholder="65 CG 001" required />
        <FormField label="Renk" name="color" required />
        <SelectField
          label="Şanzıman"
          name="transmission"
          options={['Otomatik', 'Manuel']}
        />
        <SelectField
          label="Yakıt"
          name="fuelType"
          options={['Benzin', 'Dizel', 'Hibrit', 'Elektrik']}
        />
        <SelectField
          label="Segment"
          name="segment"
          options={['Ekonomi', 'Comfort', 'SUV']}
        />
        <FormField label="Kilometre" name="mileage" min="0" type="number" required />
        <FormField
          label="Yakıt seviyesi (%)"
          max="100"
          min="0"
          name="fuelLevel"
          type="number"
          required
        />
      </fieldset>

      <fieldset className="form-section">
        <legend>Fiyatlandırma</legend>
        <FormField label="Saatlik fiyat (₺)" min="1" name="hourlyPrice" type="number" required />
        <FormField label="3 saat fiyatı (₺)" min="1" name="threeHourPrice" type="number" required />
        <FormField label="6 saat fiyatı (₺)" min="1" name="sixHourPrice" type="number" required />
        <FormField label="24 saat fiyatı (₺)" min="1" name="dailyPrice" type="number" required />
      </fieldset>

      <fieldset className="form-section">
        <legend>Zorunlu araç fotoğrafları</legend>
        {vehicleImageRequirements.slots.map((slot) => (
          <label className="form-field" key={slot}>
            <span>{imageLabels[slot]}</span>
            <input
              accept={vehicleImageRequirements.supportedMimeTypes.join(',')}
              name={slot}
              type="file"
              required
            />
            <small className="form-helper">
              JPEG, PNG veya WebP · en fazla 10 MB
            </small>
          </label>
        ))}
      </fieldset>

      <div className="form-actions">
        <Link className="button button-secondary" href="/business/vehicles">
          Vazgeç
        </Link>
        <button className="button button-primary" type="submit">
          Taslağı doğrula
        </button>
      </div>
    </form>
  );
}

function FormField({
  label,
  name,
  ...inputProps
}: {
  label: string;
  name: string;
} & React.InputHTMLAttributes<HTMLInputElement>) {
  return (
    <label className="form-field">
      <span>{label}</span>
      <input name={name} {...inputProps} />
    </label>
  );
}

function SelectField({
  label,
  name,
  options,
}: {
  label: string;
  name: string;
  options: readonly string[];
}) {
  return (
    <label className="form-field">
      <span>{label}</span>
      <select defaultValue="" name={name} required>
        <option disabled value="">Seçin</option>
        {options.map((option) => <option key={option}>{option}</option>)}
      </select>
    </label>
  );
}
