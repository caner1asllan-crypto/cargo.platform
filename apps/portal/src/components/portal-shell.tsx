import { Suspense } from 'react';

import { destroyPortalSession } from '@/app/login/actions';
import type { PortalRole } from '@/lib/auth/roles';
import { navigationForRole } from '@/lib/navigation/portal-navigation';

import { BrandMark } from './brand-mark';
import { PortalNavigation } from './portal-navigation';
import { StatusBadge } from './status-badge';

export function PortalShell({
  role,
  businessId,
  children,
}: {
  role: PortalRole;
  businessId?: string;
  children: React.ReactNode;
}) {
  const isBusiness = role.startsWith('business');
  const nav = navigationForRole(role);
  return (
    <div className="portal-shell">
      <aside className="sidebar">
        <BrandMark />
        <div className="workspace-card">
          <span>{isBusiness ? 'İşletme çalışma alanı' : 'CarGo merkez'}</span>
          <strong>
            {isBusiness ? 'Van Premium Rent a Car' : 'Yönetim Konsolu'}
          </strong>
          <small>{businessId ?? 'cargo-platform'}</small>
        </div>
        <Suspense fallback={null}>
          <PortalNavigation items={nav} variant="sidebar" />
        </Suspense>
        <div className="sidebar-footer">
          <StatusBadge tone="brand">Staging</StatusBadge>
          <p>Server-side RBAC + tenant sınırı</p>
          <form action={destroyPortalSession}>
            <button type="submit">Güvenli çıkış</button>
          </form>
        </div>
      </aside>
      <main className="portal-main">
        <div className="mobile-portal-bar">
          <BrandMark compact />
          <StatusBadge tone="brand">
            {isBusiness ? 'Business' : 'Admin'}
          </StatusBadge>
        </div>
        <Suspense fallback={null}>
          <PortalNavigation items={nav} variant="rail" />
          <PortalNavigation items={nav} variant="menu" />
        </Suspense>
        {children}
      </main>
    </div>
  );
}
