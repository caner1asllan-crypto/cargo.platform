import { notFound } from 'next/navigation';

import { DataTable } from '@/components/data-table';
import { requireCargoPermission } from '@/lib/auth/authorization';
import { adminSectionPermission } from '@/lib/auth/section-permissions';
import { adminSectionTable } from '@/lib/data/demo-data';

type AdminSectionPageProps = {
  params: Promise<{ section: string }>;
};

export default async function AdminSectionPage({
  params,
}: AdminSectionPageProps) {
  const { section } = await params;
  const permission = adminSectionPermission(section);
  if (!permission) notFound();
  await requireCargoPermission(permission);
  const table = adminSectionTable(section);
  if (!table) notFound();

  return (
    <div className="dashboard-stack">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Merkezi operasyon</p>
          <h1>{table.title}</h1>
          <p>Yetkili işlemler server-side rol kontrolü ve audit kaydı gerektirir.</p>
        </div>
      </header>
      <DataTable table={table} />
    </div>
  );
}
