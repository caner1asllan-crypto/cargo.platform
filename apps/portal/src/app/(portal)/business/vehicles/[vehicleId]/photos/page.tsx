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

type VehiclePhotosPageProps = {
  params: Promise<{ vehicleId: string }>;
};

export default async function VehiclePhotosPage({
  params,
}: VehiclePhotosPageProps) {
  const session = await requireBusinessPermission('vehicle:read');
  const { vehicleId } = await params;
  const vehicle = businessVehicleForTenant(vehicleId, session.businessId);
  if (!vehicle) notFound();

  return (
    <div className="vehicle-workspace dashboard-stack">
      <VehicleWorkspaceHeader vehicle={vehicle} />
      <VehicleWorkspaceNav
        canManagePricing={hasPermission(session.role, 'vehicle:manage')}
        current="photos"
        vehicleId={vehicle.id}
      />
      <StagingAuthorityNotice />

      <section className="media-grid" aria-label="Araç fotoğrafları">
        {vehicle.photos.map((photo, index) => (
          <article className="media-card" key={photo.id}>
            <div className="media-placeholder" aria-hidden="true">
              <span>{String(index + 1).padStart(2, '0')}</span>
              <strong>CG</strong>
            </div>
            <div className="media-card-copy">
              <div>
                <h2>{photo.label}</h2>
                <small>{photo.required ? 'Zorunlu görünüm' : 'Opsiyonel görünüm'}</small>
              </div>
              <StatusBadge tone={photo.status === 'ready' ? 'success' : 'warning'}>
                {photo.status === 'ready' ? 'Hazır' : 'Eksik'}
              </StatusBadge>
            </div>
          </article>
        ))}
      </section>
    </div>
  );
}
