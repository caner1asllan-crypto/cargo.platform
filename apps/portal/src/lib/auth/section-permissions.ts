import type { Permission } from './roles.ts';

const businessSections: Readonly<Record<string, Permission>> = {
  bookings: 'booking:read',
  revenue: 'revenue:read',
  customers: 'booking:read',
  damages: 'damage:manage',
  staff: 'staff:manage',
};

const adminSections: Readonly<Record<string, Permission>> = {
  businesses: 'business:read',
  users: 'user:read',
  vehicles: 'vehicle:read',
  bookings: 'booking:read',
  rentals: 'booking:read',
  payments: 'payment:read',
  verifications: 'verification:manage',
  support: 'support:manage',
  audit: 'audit:read',
};

export function businessSectionPermission(section: string): Permission | null {
  return businessSections[section] ?? null;
}

export function adminSectionPermission(section: string): Permission | null {
  return adminSections[section] ?? null;
}
