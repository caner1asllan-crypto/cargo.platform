import { VehicleForm } from '@/components/vehicle-form';
import { requireBusinessPermission } from '@/lib/auth/authorization';

export default async function NewVehiclePage() {
  await requireBusinessPermission('vehicle:manage');
  return (
    <div className="form-shell">
      <header className="page-heading">
        <div>
          <p className="eyebrow">Filo yayını</p>
          <h1>Yeni araç ekle</h1>
          <p>Altı zorunlu fotoğraf tamamlanmadan araç yayınlanmaz.</p>
        </div>
      </header>
      <VehicleForm />
    </div>
  );
}
