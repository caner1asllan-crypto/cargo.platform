import Link from 'next/link';

import type { VehicleDetailDTO } from '@/lib/data/rental-engine-types';

import { StatusBadge } from './status-badge';

const statusLabel = {
  AVAILABLE: 'Müsait',
  RESERVED: 'Rezerve',
  IN_USE: 'Kullanımda',
  MAINTENANCE: 'Bakımda',
  BUSINESS_BLOCK: 'Firma bloğu',
  OFFLINE: 'Çevrimdışı',
} as const;

export function VehicleWorkspaceHeader({
  vehicle,
}: {
  vehicle: VehicleDetailDTO;
}) {
  return (
    <header className="vehicle-workspace-header">
      <div className="vehicle-workspace-visual" aria-hidden="true">
        <span>CG</span>
      </div>
      <div>
        <p className="eyebrow">Araç çalışma alanı</p>
        <h1>
          {vehicle.brand} {vehicle.model} {vehicle.trim}
        </h1>
        <p>
          {vehicle.plate} · {vehicle.year} · {vehicle.location}
        </p>
      </div>
      <StatusBadge tone={vehicle.status === 'AVAILABLE' ? 'success' : 'warning'}>
        {statusLabel[vehicle.status]}
      </StatusBadge>
    </header>
  );
}

export function VehicleWorkspaceNav({
  vehicleId,
  current,
  canManagePricing,
}: {
  vehicleId: string;
  current: 'overview' | 'photos' | 'damages' | 'pricing';
  canManagePricing: boolean;
}) {
  const base = `/business/vehicles/${vehicleId}`;
  const items = [
    { id: 'overview', href: base, label: 'Genel Bakış' },
    { id: 'photos', href: `${base}/photos`, label: 'Fotoğraflar' },
    { id: 'damages', href: `${base}/damages`, label: 'Kusurlar' },
    ...(canManagePricing
      ? [{ id: 'pricing', href: `${base}/pricing`, label: 'Fiyatlandırma' }]
      : []),
  ];
  return (
    <nav className="vehicle-workspace-nav" aria-label="Araç yönetimi">
      {items.map((item) => (
        <Link
          aria-current={item.id === current ? 'page' : undefined}
          href={item.href}
          key={item.id}
        >
          {item.label}
        </Link>
      ))}
    </nav>
  );
}

export function StagingAuthorityNotice() {
  return (
    <aside className="staging-authority-notice">
      <strong>Staging görünümü</strong>
      <p>
        Bu sayfa güvenli demo DTO’larını gösterir. Production mutasyonlarında rol,
        tenant ve araç sahipliği CarGo Backend tarafından yeniden doğrulanır.
      </p>
    </aside>
  );
}
