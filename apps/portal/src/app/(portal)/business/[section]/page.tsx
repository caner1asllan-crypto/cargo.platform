import { notFound } from 'next/navigation';

import { DataTable } from '@/components/data-table';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { businessSectionPermission } from '@/lib/auth/section-permissions';
import { businessSectionTable } from '@/lib/data/demo-data';

type BusinessSectionPageProps = {
  params: Promise<{ section: string }>;
};

export default async function BusinessSectionPage({
  params,
}: BusinessSectionPageProps) {
  const { section } = await params;
  const permission = businessSectionPermission(section);
  if (!permission) notFound();
  await requireBusinessPermission(permission);
  const table = businessSectionTable(section);
  if (!table) notFound();

  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">İşletme operasyonu</p>
          <h1>{table.title}</h1>
          <p>Veriler tenant sınırı içinde ve rol yetkilerine göre sunulur.</p>
        </div>
      </header>
      <DataTable table={table} />
    </div>
  );
}
