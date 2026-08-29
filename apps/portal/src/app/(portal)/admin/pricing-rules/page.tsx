import { StatusBadge } from '@/components/status-badge';
import { StagingAuthorityNotice } from '@/components/vehicle-workspace';
import { requireCargoPermission } from '@/lib/auth/authorization';
import { demoPricingRules } from '@/lib/data/rental-engine-demo';

function tone(status: string) {
  if (status === 'active') return 'success' as const;
  if (status === 'scheduled') return 'warning' as const;
  return 'neutral' as const;
}

export default async function AdminPricingRulesPage() {
  await requireCargoPermission('pricingRule:manage');

  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Marketplace politikası</p>
          <h1>Fiyat Kuralları</h1>
          <p>Versiyonlu fiyat, komisyon ve bölge kurallarını merkezi yönetin.</p>
        </div>
        <StatusBadge tone="brand">Pricing Engine</StatusBadge>
      </header>
      <StagingAuthorityNotice />

      <section className="pricing-rule-list" aria-label="Platform fiyat kuralları">
        {demoPricingRules.map((rule) => (
          <article className="pricing-rule-card" key={rule.id}>
            <div className="rule-version" aria-hidden="true">v{rule.version}</div>
            <div>
              <div className="pricing-rule-heading">
                <div>
                  <p className="eyebrow">{rule.scope}</p>
                  <h2>{rule.name}</h2>
                </div>
                <StatusBadge tone={tone(rule.status)}>{rule.status}</StatusBadge>
              </div>
              <p>{rule.summary}</p>
              <small>
                Başlangıç: {rule.effectiveFrom} · Güncelleyen: {rule.updatedBy}
              </small>
            </div>
          </article>
        ))}
      </section>
    </div>
  );
}
