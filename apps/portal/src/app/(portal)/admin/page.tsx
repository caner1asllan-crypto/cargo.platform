import { DashboardView } from '@/components/dashboard-view';
import { requireCargoPermission } from '@/lib/auth/authorization';
import { adminDashboard } from '@/lib/data/demo-data';

export default async function AdminDashboardPage() {
  await requireCargoPermission('business:read');
  return (
    <DashboardView
      actionHref="/admin/businesses"
      actionLabel="Başvuruları incele"
      data={adminDashboard}
      secondaryActionHref="/admin/audit"
      secondaryActionLabel="Audit kayıtları"
      subtitle="İşletme, güven, finans ve destek operasyonunun merkezi görünümü."
      title="CarGo Yönetim Konsolu"
    />
  );
}
