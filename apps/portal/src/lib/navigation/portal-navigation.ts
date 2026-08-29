import {
  hasPermission,
  type Permission,
  type PortalRole,
} from '../auth/roles.ts';

export type PortalNavItem = {
  href: string;
  label: string;
  icon: string;
  permission: Permission;
};

const businessNavigation: readonly PortalNavItem[] = [
  {
    href: '/business',
    label: 'Genel Bakış',
    icon: '⌂',
    permission: 'business:read',
  },
  {
    href: '/business/vehicles',
    label: 'Araçlarım',
    icon: '◈',
    permission: 'vehicle:read',
  },
  {
    href: '/business/availability',
    label: 'Müsaitlik',
    icon: '◫',
    permission: 'vehicle:read',
  },
  {
    href: '/business/bookings',
    label: 'Rezervasyonlar',
    icon: '▣',
    permission: 'booking:read',
  },
  {
    href: '/business/revenue',
    label: 'Kazançlar',
    icon: '₺',
    permission: 'revenue:read',
  },
  {
    href: '/business/customers',
    label: 'Müşteriler',
    icon: '◎',
    permission: 'booking:read',
  },
  {
    href: '/business/damages',
    label: 'Hasarlar',
    icon: '!',
    permission: 'damage:manage',
  },
  {
    href: '/business/staff',
    label: 'Ekip',
    icon: '◇',
    permission: 'staff:manage',
  },
];

const adminNavigation: readonly PortalNavItem[] = [
  {
    href: '/admin',
    label: 'Genel Bakış',
    icon: '⌂',
    permission: 'business:read',
  },
  {
    href: '/admin/businesses',
    label: 'İşletmeler',
    icon: '▦',
    permission: 'business:read',
  },
  {
    href: '/admin/users',
    label: 'Kullanıcılar',
    icon: '◎',
    permission: 'user:read',
  },
  {
    href: '/admin/vehicles',
    label: 'Araçlar',
    icon: '◈',
    permission: 'vehicle:read',
  },
  {
    href: '/admin/bookings',
    label: 'Rezervasyonlar',
    icon: '▣',
    permission: 'booking:read',
  },
  {
    href: '/admin/rentals',
    label: 'Kiralamalar',
    icon: '↔',
    permission: 'booking:read',
  },
  {
    href: '/admin/zones',
    label: 'Teslim Bölgeleri',
    icon: '⌖',
    permission: 'zone:manage',
  },
  {
    href: '/admin/pricing-rules',
    label: 'Fiyat Kuralları',
    icon: '％',
    permission: 'pricingRule:manage',
  },
  {
    href: '/admin/payments',
    label: 'Ödemeler',
    icon: '₺',
    permission: 'payment:read',
  },
  {
    href: '/admin/verifications',
    label: 'Doğrulamalar',
    icon: '✓',
    permission: 'verification:manage',
  },
  {
    href: '/admin/support',
    label: 'Destek',
    icon: '?',
    permission: 'support:manage',
  },
  {
    href: '/admin/audit',
    label: 'Audit Logları',
    icon: '≡',
    permission: 'audit:read',
  },
];

export function navigationForRole(role: PortalRole): PortalNavItem[] {
  const items = role.startsWith('business')
    ? businessNavigation
    : adminNavigation;
  return items.filter((item) => hasPermission(role, item.permission));
}
