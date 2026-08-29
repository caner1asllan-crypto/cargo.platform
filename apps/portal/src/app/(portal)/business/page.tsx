import { DashboardView } from '@/components/dashboard-view';
import { requireBusinessPermission } from '@/lib/auth/authorization';
import { businessDashboard } from '@/lib/data/demo-data';

export default async function BusinessDashboardPage() {
  await requireBusinessPermission('business:read');
  return (
    <DashboardView
      actionHref="/business/vehicles/new"
      actionLabel="Araç ekle"
      data={businessDashboard}
      secondaryActionHref="/business/revenue"
      secondaryActionLabel="Kazançları incele"
      subtitle="Filo, rezervasyon, hasar ve finans operasyonunuzun güncel görünümü."
      title="İşletme Genel Bakış"
    />
  );
}
