'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

import type { PortalNavItem } from '@/lib/navigation/portal-navigation';

function isActivePath(pathname: string, href: string): boolean {
  if (href === '/business' || href === '/admin') return pathname === href;
  return pathname === href || pathname.startsWith(href + '/');
}

function NavigationLinks({
  items,
  pathname,
}: {
  items: readonly PortalNavItem[];
  pathname: string;
}) {
  return items.map((item) => {
    const active = isActivePath(pathname, item.href);
    return (
      <Link
        aria-current={active ? 'page' : undefined}
        data-active={active || undefined}
        href={item.href}
        key={item.href}
      >
        <span aria-hidden="true">{item.icon}</span>
        {item.label}
      </Link>
    );
  });
}

export function PortalNavigation({
  items,
  variant,
}: {
  items: readonly PortalNavItem[];
  variant: 'sidebar' | 'rail' | 'menu';
}) {
  const pathname = usePathname();

  if (variant === 'menu') {
    const current =
      items.find((item) => isActivePath(pathname, item.href))?.label ??
      'Portal bölümleri';
    return (
      <details className="mobile-portal-menu">
        <summary>
          <span>Menü</span>
          <strong>{current}</strong>
        </summary>
        <nav aria-label="Mobil portal menüsü">
          <NavigationLinks items={items} pathname={pathname} />
        </nav>
      </details>
    );
  }

  return (
    <nav
      aria-label={
        variant === 'sidebar'
          ? 'Portal navigasyonu'
          : 'Mobil portal navigasyonu'
      }
      className={variant === 'rail' ? 'mobile-portal-nav' : undefined}
    >
      <NavigationLinks items={items} pathname={pathname} />
    </nav>
  );
}
