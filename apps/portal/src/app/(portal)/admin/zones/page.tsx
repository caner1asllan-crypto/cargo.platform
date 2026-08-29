import { StatusBadge } from '@/components/status-badge';
import { StagingAuthorityNotice } from '@/components/vehicle-workspace';
import { requireCargoPermission } from '@/lib/auth/authorization';
import { demoZones } from '@/lib/data/rental-engine-demo';
import { formatTry } from '@/lib/format/money';

export default async function AdminZonesPage() {
  await requireCargoPermission('zone:manage');

  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Şehir operasyonu</p>
          <h1>CarGo Teslim Bölgeleri</h1>
          <p>Pickup, drop-off, kapasite ve çalışma saatleri merkezden yönetilir.</p>
        </div>
        <StatusBadge tone="brand">Van pilotu</StatusBadge>
      </header>
      <StagingAuthorityNotice />

      <section className="zone-grid" aria-label="Van hizmet bölgeleri">
        {demoZones.map((zone) => (
          <article className="zone-card" key={zone.id}>
            <div className="zone-map-placeholder" aria-hidden="true">
              <span>VAN</span>
              <strong>{zone.polygonVertexCount}</strong>
              <small>polygon noktası</small>
            </div>
            <div className="zone-card-copy">
              <div className="zone-card-heading">
                <div>
                  <p className="eyebrow">{zone.city}</p>
                  <h2>{zone.name}</h2>
                </div>
                <StatusBadge tone={zone.active ? 'success' : 'warning'}>
                  {zone.active ? 'Aktif' : 'Taslak'}
                </StatusBadge>
              </div>
              <dl>
                <div><dt>İşlemler</dt><dd>{zone.pickupAllowed ? 'Pickup' : ''}{zone.dropoffAllowed ? ' · Drop-off' : ''}</dd></div>
                <div><dt>Kapasite</dt><dd>{zone.capacity} araç</dd></div>
                <div><dt>Saatler</dt><dd>{zone.operatingHours}</dd></div>
                <div><dt>Ek ücret</dt><dd>{zone.extraFeeMinor ? formatTry(zone.extraFeeMinor) : 'Yok'}</dd></div>
              </dl>
            </div>
          </article>
        ))}
      </section>
    </div>
  );
}
