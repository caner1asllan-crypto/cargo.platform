import assert from 'node:assert/strict';
import test from 'node:test';

import { hasPermission } from '../src/lib/auth/roles.ts';
import { validateVehicleInput } from '../src/lib/validation/vehicle.ts';

const validImage = {
  fileName: 'vehicle.webp',
  mimeType: 'image/webp',
  sizeBytes: 400_000,
};

test('business staff cannot access finance or admin capabilities', () => {
  assert.equal(hasPermission('businessStaff', 'revenue:read'), false);
  assert.equal(hasPermission('businessStaff', 'payment:refund'), false);
  assert.equal(hasPermission('businessStaff', 'audit:read'), false);
});

test('malformed vehicle input and unsupported upload are rejected', () => {
  const result = validateVehicleInput({
    brand: '',
    model: 'Clio',
    trim: 'Touch',
    year: 1994,
    plate: 'INVALID',
    mileage: -1,
    hourlyPriceMinor: 0,
    threeHourPriceMinor: 0,
    sixHourPriceMinor: 0,
    dailyPriceMinor: 0,
    images: {
      front: { ...validImage, mimeType: 'image/svg+xml' },
      rear: validImage,
      right: validImage,
      left: validImage,
      frontInterior: validImage,
      rearInterior: validImage,
    },
  });

  assert.equal(result.valid, false);
  if (!result.valid) {
    assert.ok(result.errors.length >= 5);
    assert.ok(result.errors.some((error) => error.includes('desteklenmiyor')));
  }
});

test('vehicle cannot publish without all six required images', () => {
  const result = validateVehicleInput({
    brand: 'Renault',
    model: 'Clio',
    trim: 'Touch',
    year: 2024,
    plate: '65 CG 001',
    mileage: 12_400,
    hourlyPriceMinor: 22_900,
    threeHourPriceMinor: 59_900,
    sixHourPriceMinor: 94_900,
    dailyPriceMinor: 159_000,
    images: { front: validImage },
  });
  assert.equal(result.valid, false);
  if (!result.valid) {
    assert.ok(result.errors.some((error) => error.includes('rear fotoğrafı')));
  }
});
