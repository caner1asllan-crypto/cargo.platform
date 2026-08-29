import { AvailabilityCalendar } from '@/components/availability-calendar';
import { StatusBadge } from '@/components/status-badge';
import { StagingAuthorityNotice } from '@/components/vehicle-workspace';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { demoAvailabilityDays } from '@/lib/data/rental-engine-demo';

export default async function BusinessAvailabilityPage() {
  await requireBusinessPermission('vehicle:read');

  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Filo planlama</p>
          <h1>Müsaitlik Takvimi</h1>
          <p>
            Rezervasyon, bakım ve firma bloklarını tek zaman çizgisinde izleyin.
          </p>
        </div>
        <StatusBadge tone="brand">28 Ağu – 3 Eyl</StatusBadge>
      </header>

      <StagingAuthorityNotice />

      <section className="availability-summary" aria-label="Takvim özeti">
        <article>
          <span>Müsait</span>
          <strong>11</strong>
          <small>Rezervasyona açık araç</small>
        </article>
        <article>
          <span>Rezerve / kullanımda</span>
          <strong>3</strong>
          <small>Aktif operasyon</small>
        </article>
        <article>
          <span>Firma bloğu / bakım</span>
          <strong>1</strong>
          <small>Yayına kapalı araç</small>
        </article>
      </section>

      <AvailabilityCalendar days={demoAvailabilityDays} />
    </div>
  );
}
