export const portalRoles = [
  'businessOwner',
  'businessManager',
  'businessStaff',
  'cargoAdmin',
  'cargoSupport',
  'cargoFinance',
] as const;

export type PortalRole = (typeof portalRoles)[number];

export type Permission =
  | 'business:read'
  | 'business:manage'
  | 'vehicle:read'
  | 'vehicle:manage'
  | 'booking:read'
  | 'booking:manage'
  | 'revenue:read'
  | 'damage:manage'
  | 'staff:manage'
  | 'user:read'
  | 'verification:manage'
  | 'payment:read'
  | 'payment:refund'
  | 'support:manage'
  | 'audit:read'
  | 'zone:manage'
  | 'pricingRule:manage';

const rolePermissions: Record<PortalRole, ReadonlySet<Permission>> = {
  businessOwner: new Set([
    'business:read',
    'business:manage',
    'vehicle:read',
    'vehicle:manage',
    'booking:read',
    'booking:manage',
    'revenue:read',
    'damage:manage',
    'staff:manage',
  ]),
  businessManager: new Set([
    'business:read',
    'vehicle:read',
    'vehicle:manage',
    'booking:read',
    'booking:manage',
    'revenue:read',
    'damage:manage',
    'staff:manage',
  ]),
  businessStaff: new Set([
    'business:read',
    'vehicle:read',
    'booking:read',
    'damage:manage',
  ]),
  cargoAdmin: new Set([
    'business:read',
    'business:manage',
    'vehicle:read',
    'vehicle:manage',
    'booking:read',
    'booking:manage',
    'revenue:read',
    'damage:manage',
    'staff:manage',
    'user:read',
    'verification:manage',
    'payment:read',
    'payment:refund',
    'support:manage',
    'audit:read',
    'zone:manage',
    'pricingRule:manage',
  ]),
  cargoSupport: new Set([
    'business:read',
    'vehicle:read',
    'booking:read',
    'user:read',
    'support:manage',
    'audit:read',
  ]),
  cargoFinance: new Set([
    'business:read',
    'booking:read',
    'revenue:read',
    'payment:read',
    'payment:refund',
    'audit:read',
  ]),
};

export function isPortalRole(value: string): value is PortalRole {
  return portalRoles.includes(value as PortalRole);
}

export function hasPermission(
  role: PortalRole,
  permission: Permission,
): boolean {
  return rolePermissions[role].has(permission);
}

export function isBusinessRole(role: PortalRole): boolean {
  return role.startsWith('business');
}

export function isCargoRole(role: PortalRole): boolean {
  return role.startsWith('cargo');
}
