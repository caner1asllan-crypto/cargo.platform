import assert from 'node:assert/strict';
import test from 'node:test';

import {
  adminSectionPermission,
  businessSectionPermission,
} from '../src/lib/auth/section-permissions.ts';
import { businessVehicleForTenant } from '../src/lib/data/rental-engine-demo.ts';
import { navigationForRole } from '../src/lib/navigation/portal-navigation.ts';
import {
  validateAvailabilityBlock,
  validatePricingRule,
  validateZone,
} from '../src/lib/validation/rental-engine.ts';

test('permission-aware navigation hides privileged surfaces', () => {
  const staffPaths = navigationForRole('businessStaff').map((item) => item.href);
  assert.ok(staffPaths.includes('/business/vehicles'));
  assert.ok(staffPaths.includes('/business/availability'));
  assert.equal(staffPaths.includes('/business/revenue'), false);
  assert.equal(staffPaths.includes('/business/staff'), false);

  const financePaths = navigationForRole('cargoFinance').map((item) => item.href);
  assert.ok(financePaths.includes('/admin/payments'));
  assert.equal(financePaths.includes('/admin/zones'), false);
  assert.equal(financePaths.includes('/admin/pricing-rules'), false);

  const adminPaths = navigationForRole('cargoAdmin').map((item) => item.href);
  assert.ok(adminPaths.includes('/admin/zones'));
  assert.ok(adminPaths.includes('/admin/pricing-rules'));
});

test('dynamic portal sections resolve to explicit permissions', () => {
  assert.equal(businessSectionPermission('revenue'), 'revenue:read');
  assert.equal(businessSectionPermission('staff'), 'staff:manage');
  assert.equal(businessSectionPermission('unknown'), null);
  assert.equal(adminSectionPermission('payments'), 'payment:read');
  assert.equal(adminSectionPermission('audit'), 'audit:read');
  assert.equal(adminSectionPermission('unknown'), null);
});

test('staging vehicle DTO remains tenant scoped', () => {
  assert.equal(
    businessVehicleForTenant('clio-white', 'van-premium-rent')?.plate,
    '65 CG 001',
  );
  assert.equal(
    businessVehicleForTenant('clio-white', 'another-business'),
    null,
  );
});

test('availability blocks require a valid time range and reason', () => {
  assert.deepEqual(
    validateAvailabilityBlock({
      vehicleId: 'vehicle-1',
      startAt: '2026-08-31T14:00:00+03:00',
      endAt: '2026-08-31T18:00:00+03:00',
      status: 'BUSINESS_BLOCK',
      reason: 'Firma teslimatı',
    }),
    { valid: true },
  );
  const invalid = validateAvailabilityBlock({
    vehicleId: '',
    startAt: '2026-08-31T18:00:00+03:00',
    endAt: '2026-08-31T14:00:00+03:00',
    status: 'MAINTENANCE',
    reason: 'x',
  });
  assert.equal(invalid.valid, false);
  if (!invalid.valid) assert.equal(invalid.errors.length, 3);
});

test('pricing rules use positive minor-unit values', () => {
  assert.deepEqual(
    validatePricingRule({
      perMinuteMinor: 499,
      hourlyMinor: 22900,
      dailyMinor: 159000,
      weeklyMinor: 899000,
      includedKm: 250,
      extraKmPriceMinor: 1190,
      depositMinor: 500000,
    }),
    { valid: true },
  );
  const invalid = validatePricingRule({
    perMinuteMinor: 0,
    hourlyMinor: 22900,
    dailyMinor: 159000,
    weeklyMinor: 2000000,
    includedKm: -1,
    extraKmPriceMinor: 1190,
    depositMinor: -1,
  });
  assert.equal(invalid.valid, false);
});

test('zones require a closed, valid polygon and an allowed operation', () => {
  assert.deepEqual(
    validateZone({
      name: 'İpekyolu',
      capacity: 30,
      pickupAllowed: true,
      dropoffAllowed: true,
      coordinates: [
        [43.35, 38.48],
        [43.38, 38.48],
        [43.38, 38.51],
        [43.35, 38.48],
      ],
    }),
    { valid: true },
  );
  const invalid = validateZone({
    name: 'X',
    capacity: -1,
    pickupAllowed: false,
    dropoffAllowed: false,
    coordinates: [
      [500, 95],
      [43.38, 38.48],
      [43.38, 38.51],
    ],
  });
  assert.equal(invalid.valid, false);
  if (!invalid.valid) assert.ok(invalid.errors.length >= 5);
});
