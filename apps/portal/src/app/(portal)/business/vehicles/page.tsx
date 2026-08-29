import Link from 'next/link';

import { StatusBadge } from '@/components/status-badge';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { hasPermission } from '@/lib/auth/roles';
import { businessVehicles } from '@/lib/data/demo-data';

function statusTone(status: string) {
  if (status === 'Müsait') return 'success' as const;
  if (status === 'Bakımda') return 'warning' as const;
  return 'neutral' as const;
}

export default async function BusinessVehiclesPage() {
  const session = await requireBusinessPermission('vehicle:read');
  const canManageVehicles = hasPermission(session.role, 'vehicle:manage');
  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Filo yönetimi</p>
          <h1>Araçlarım</h1>
          <p>Yalnız kendi işletmenize ait araç ve yayın durumlarını yönetin.</p>
        </div>
        {canManageVehicles && (
          <div className="heading-actions">
            <Link className="button button-primary" href="/business/vehicles/new">
              Yeni araç ekle
            </Link>
          </div>
        )}
      </header>

      <section className="vehicle-grid" aria-label="İşletme araçları">
        {businessVehicles.map((vehicle) => (
          <Link
            className="vehicle-card-link"
            href={`/business/vehicles/${vehicle.id}`}
            key={vehicle.id}
          >
            <article className="vehicle-card">
              <div className="vehicle-card-visual" aria-hidden="true">▰</div>
              <div className="vehicle-card-body">
                <h2>{vehicle.model}</h2>
                <p>{vehicle.plate} · {vehicle.location}</p>
                <small>{vehicle.hourlyPrice} / saat · Yakıt {vehicle.fuelLevel}</small>
                <div className="vehicle-card-meta">
                  <StatusBadge tone={statusTone(vehicle.status)}>
                    {vehicle.status}
                  </StatusBadge>
                  <StatusBadge tone={vehicle.galleryComplete ? 'success' : 'warning'}>
                    {vehicle.galleryComplete ? 'Galeri tamam' : 'Fotoğraf eksik'}
                  </StatusBadge>
                </div>
              </div>
            </article>
          </Link>
        ))}
      </section>
    </div>
  );
}
