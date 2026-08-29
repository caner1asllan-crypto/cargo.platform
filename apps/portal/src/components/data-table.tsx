import type { PortalTable } from '@/lib/data/types';

import { StatusBadge } from './status-badge';

function toneFor(value: string) {
  const normalized = value.toLocaleLowerCase('tr-TR');
  if (
    normalized.includes('aktif') ||
    normalized.includes('tamamlandı') ||
    normalized.includes('doğrulan')
  ) {
    return 'success' as const;
  }
  if (
    normalized.includes('bekli') ||
    normalized.includes('incele') ||
    normalized.includes('yaklaşan')
  ) {
    return 'warning' as const;
  }
  if (normalized.includes('hata') || normalized.includes('redded')) {
    return 'danger' as const;
  }
  return 'neutral' as const;
}

export function DataTable({ table }: { table: PortalTable }) {
  return (
    <section className="panel table-panel">
      <div className="panel-heading">
        <div>
          <p className="eyebrow">Operasyon görünümü</p>
          <h2>{table.title}</h2>
          <p>{table.description}</p>
        </div>
        <StatusBadge tone="brand">Tenant filtreli</StatusBadge>
      </div>
      <div className="table-scroll">
        <table>
          <thead>
            <tr>
              {table.columns.map((column) => (
                <th key={column.key}>{column.label}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {table.rows.map((row) => (
              <tr key={row.id}>
                {table.columns.map((column, index) => (
                  <td key={column.key}>
                    {column.key === 'status' ? (
                      <StatusBadge tone={toneFor(row[column.key] ?? '')}>
                        {row[column.key]}
                      </StatusBadge>
                    ) : (
                      <span className={index === 0 ? 'cell-primary' : ''}>
                        {row[column.key]}
                      </span>
                    )}
                  </td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </section>
  );
}
