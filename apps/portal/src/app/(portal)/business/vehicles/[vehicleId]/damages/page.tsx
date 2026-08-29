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

type VehicleDamagesPageProps = {
  params: Promise<{ vehicleId: string }>;
};

export default async function VehicleDamagesPage({
  params,
}: VehicleDamagesPageProps) {
  const session = await requireBusinessPermission('damage:manage');
  const { vehicleId } = await params;
  const vehicle = businessVehicleForTenant(vehicleId, session.businessId);
  if (!vehicle) notFound();

  return (
    <div className="vehicle-workspace dashboard-stack">
      <VehicleWorkspaceHeader vehicle={vehicle} />
      <VehicleWorkspaceNav
        canManagePricing={hasPermission(session.role, 'vehicle:manage')}
        current="damages"
        vehicleId={vehicle.id}
      />
      <StagingAuthorityNotice />

      {vehicle.damages.length === 0 ? (
        <section className="empty-operation-state">
          <span aria-hidden="true">✓</span>
          <h2>Kayıtlı mevcut kusur yok</h2>
          <p>Yeni kayıtlar production storage ve audit akışıyla saklanır.</p>
        </section>
      ) : (
        <section className="damage-record-list" aria-label="Mevcut araç kusurları">
          {vehicle.damages.map((damage) => (
            <article className="damage-record" key={damage.id}>
              <div className="damage-photo-placeholder" aria-hidden="true">CG</div>
              <div>
                <div className="damage-record-heading">
                  <div>
                    <p className="eyebrow">{damage.area}</p>
                    <h2>{damage.description}</h2>
                  </div>
                  <StatusBadge tone="warning">Mevcut kusur</StatusBadge>
                </div>
                <p>
                  {new Intl.DateTimeFormat('tr-TR', {
                    dateStyle: 'medium',
                    timeStyle: 'short',
                    timeZone: 'Europe/Istanbul',
                  }).format(new Date(damage.recordedAt))}
                  {' · '}{damage.photoCount} fotoğraf · Kaynak: {damage.source}
                </p>
              </div>
            </article>
          ))}
        </section>
      )}
    </div>
  );
}
