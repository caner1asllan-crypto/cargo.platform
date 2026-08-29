import { notFound } from 'next/navigation';

import { StatusBadge } from '@/components/status-badge';
import {
  StagingAuthorityNotice,
  VehicleWorkspaceHeader,
  VehicleWorkspaceNav,
} from '@/components/vehicle-workspace';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { businessVehicleForTenant } from '@/lib/data/rental-engine-demo';
import { formatTry } from '@/lib/format/money';

type VehiclePricingPageProps = {
  params: Promise<{ vehicleId: string }>;
};

export default async function VehiclePricingPage({
  params,
}: VehiclePricingPageProps) {
  const session = await requireBusinessPermission('vehicle:manage');
  const { vehicleId } = await params;
  const vehicle = businessVehicleForTenant(vehicleId, session.businessId);
  if (!vehicle) notFound();

  return (
    <div className="vehicle-workspace dashboard-stack">
      <VehicleWorkspaceHeader vehicle={vehicle} />
      <VehicleWorkspaceNav
        canManagePricing
        current="pricing"
        vehicleId={vehicle.id}
      />
      <StagingAuthorityNotice />

      <section className="pricing-engine-panel">
        <div className="panel-heading">
          <div>
            <p className="eyebrow">Merkezi Pricing Engine</p>
            <h2>Aktif fiyat versiyonu</h2>
            <p>Mobil istemci fiyat hesaplamaz; tüm tutarlar backend teklifidir.</p>
          </div>
          <StatusBadge tone="success">Aktif</StatusBadge>
        </div>
        <div className="pricing-tier-grid">
          {vehicle.pricing.tiers.map((tier) => (
            <article key={tier.key}>
              <span>{tier.label}</span>
              <strong>{formatTry(tier.amountMinor)}</strong>
            </article>
          ))}
        </div>
        <dl className="definition-grid pricing-definition-grid">
          <div><dt>Dahil km</dt><dd>{vehicle.pricing.includedKm} km</dd></div>
          <div><dt>Ek km</dt><dd>{formatTry(vehicle.pricing.extraKmPriceMinor)}</dd></div>
          <div><dt>Hizmet bedeli</dt><dd>{formatTry(vehicle.pricing.serviceFeeMinor)}</dd></div>
          <div><dt>Rezervasyon bedeli</dt><dd>{formatTry(vehicle.pricing.reservationFeeMinor)}</dd></div>
          <div><dt>Provizyon</dt><dd>{formatTry(vehicle.pricing.depositMinor)}</dd></div>
          <div><dt>İndirim</dt><dd>%{vehicle.pricing.discountPercent}</dd></div>
        </dl>
      </section>
    </div>
  );
}
