import Link from 'next/link';
import { notFound } from 'next/navigation';

import { StatusBadge } from '@/components/status-badge';
import {
  StagingAuthorityNotice,
  VehicleWorkspaceHeader,
  VehicleWorkspaceNav,
} from '@/components/vehicle-workspace';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { hasPermission } from '@/lib/auth/roles';
import { businessVehicleForTenant } from '@/lib/data/rental-engine-demo';

type VehiclePageProps = {
  params: Promise<{ vehicleId: string }>;
};

export default async function BusinessVehiclePage({ params }: VehiclePageProps) {
  const session = await requireBusinessPermission('vehicle:read');
  const { vehicleId } = await params;
  const vehicle = businessVehicleForTenant(vehicleId, session.businessId);
  if (!vehicle) notFound();
  const canManagePricing = hasPermission(session.role, 'vehicle:manage');

  return (
    <div className="vehicle-workspace dashboard-stack">
      <VehicleWorkspaceHeader vehicle={vehicle} />
      <VehicleWorkspaceNav
        canManagePricing={canManagePricing}
        current="overview"
        vehicleId={vehicle.id}
      />
      <StagingAuthorityNotice />

      <section className="vehicle-detail-grid" aria-label="Araç operasyon özeti">
        <article className="detail-panel detail-panel-wide">
          <div className="panel-heading compact-heading">
            <div>
              <p className="eyebrow">Araç durumu</p>
              <h2>Operasyon bilgileri</h2>
            </div>
            <StatusBadge tone={vehicle.keylessAvailable ? 'success' : 'neutral'}>
              {vehicle.keylessAvailable ? 'Keyless hazır' : 'Fiziksel teslim'}
            </StatusBadge>
          </div>
          <dl className="definition-grid">
            <div><dt>Renk</dt><dd>{vehicle.color}</dd></div>
            <div><dt>Şanzıman</dt><dd>{vehicle.transmission}</dd></div>
            <div><dt>Yakıt</dt><dd>{vehicle.fuelType}</dd></div>
            <div><dt>Segment</dt><dd>{vehicle.segment}</dd></div>
            <div><dt>Yakıt seviyesi</dt><dd>%{vehicle.fuelLevel}</dd></div>
            <div><dt>Tahmini menzil</dt><dd>{vehicle.estimatedRangeKm} km</dd></div>
            <div><dt>Kilometre</dt><dd>{vehicle.mileageKm.toLocaleString('tr-TR')} km</dd></div>
            <div><dt>Sağlayıcı</dt><dd>{vehicle.providerName}</dd></div>
          </dl>
        </article>

        <article className="detail-panel">
          <p className="eyebrow">Yayın kalitesi</p>
          <h2>Galeri</h2>
          <strong className="detail-value">
            {vehicle.photos.filter((photo) => photo.status === 'ready').length} / 8
          </strong>
          <p>Zorunlu altı görünüm ve opsiyonel dashboard/bagaj.</p>
          <Link href={`/business/vehicles/${vehicle.id}/photos`}>Galeriyi incele →</Link>
        </article>

        <article className="detail-panel">
          <p className="eyebrow">Şeffaf teslim</p>
          <h2>Mevcut kusurlar</h2>
          <strong className="detail-value">{vehicle.damages.length}</strong>
          <p>Müşteriye kiralama öncesinde gösterilen kayıtlar.</p>
          <Link href={`/business/vehicles/${vehicle.id}/damages`}>Kusurları incele →</Link>
        </article>
      </section>
    </div>
  );
}
