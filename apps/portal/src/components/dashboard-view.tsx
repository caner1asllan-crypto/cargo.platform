import Link from 'next/link';

import type { DashboardData } from '@/lib/data/types';

import { DataTable } from './data-table';
import { StatusBadge } from './status-badge';

export function DashboardView({
  title,
  subtitle,
  data,
  actionHref,
  actionLabel,
  secondaryActionHref,
  secondaryActionLabel,
}: {
  title: string;
  subtitle: string;
  data: DashboardData;
  actionHref: string;
  actionLabel: string;
  secondaryActionHref: string;
  secondaryActionLabel: string;
}) {
  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">27 Ağustos 2026 · Van</p>
          <h1>{title}</h1>
          <p>{subtitle}</p>
        </div>
        <div className="heading-actions">
          <Link className="button button-secondary" href={secondaryActionHref}>
            {secondaryActionLabel}
          </Link>
          <Link className="button button-primary" href={actionHref}>
            {actionLabel}
          </Link>
        </div>
      </header>

      <section className="metric-grid" aria-label="Özet metrikler">
        {data.metrics.map((metric) => (
          <article className="metric-card" key={metric.label}>
            <div className="metric-card-top">
              <span>{metric.label}</span>
              <span className={'metric-dot metric-' + (metric.tone ?? 'default')} />
            </div>
            <strong>{metric.value}</strong>
            <small>{metric.trend ?? 'Güncel operasyon verisi'}</small>
          </article>
        ))}
      </section>

      <div className="dashboard-columns">
        <DataTable table={data.primaryTable} />
        <aside className="panel notice-panel">
          <div className="panel-heading compact-heading">
            <div>
              <p className="eyebrow">Dikkat gerekenler</p>
              <h2>Operasyon akışı</h2>
            </div>
          </div>
          <div className="notice-list">
            {data.notices.map((notice) => (
              <article className="notice-card" key={notice.id}>
                <StatusBadge tone={notice.tone === 'neutral' ? 'neutral' : notice.tone}>
                  {notice.tone === 'danger'
                    ? 'Aksiyon'
                    : notice.tone === 'warning'
                      ? 'Kontrol'
                      : 'Bilgi'}
                </StatusBadge>
                <h3>{notice.title}</h3>
                <p>{notice.detail}</p>
              </article>
            ))}
          </div>
        </aside>
      </div>
    </div>
  );
}
