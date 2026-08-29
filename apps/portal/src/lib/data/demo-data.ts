import type {
  DashboardData,
  PortalTable,
  VehicleRecord,
} from './types';

export const businessDashboard: DashboardData = {
  metrics: [
    { label: 'Toplam araç', value: '15' },
    { label: 'Müsait araç', value: '11', tone: 'success', trend: '+2 bugün' },
    { label: 'Kiradaki araç', value: '3', tone: 'default' },
    { label: 'Bakımda', value: '1', tone: 'warning' },
    { label: 'Aylık brüt ciro', value: '₺184.760', trend: '+%12,4' },
    { label: 'Platform komisyonu', value: '₺27.714' },
    { label: 'İşletmeye ödenecek', value: '₺151.908', tone: 'success' },
    { label: 'Hasar bildirimi', value: '2', tone: 'danger' },
  ],
  primaryTable: {
    title: 'Son kiralamalar',
    description: 'Van Premium Rent a Car filosundaki son işlemler',
    columns: [
      { key: 'vehicle', label: 'Araç' },
      { key: 'customer', label: 'Müşteri' },
      { key: 'period', label: 'Süre' },
      { key: 'amount', label: 'Tutar' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: 'rent-1001',
        vehicle: 'Renault Clio · 65 CG 001',
        customer: 'Caner Aslan',
        period: '3 saat',
        amount: '₺766',
        status: 'Aktif',
      },
      {
        id: 'rent-1002',
        vehicle: 'Fiat Egea · 65 CG 003',
        customer: 'Elif Yılmaz',
        period: '24 saat',
        amount: '₺1.884',
        status: 'Yaklaşan',
      },
      {
        id: 'rent-1003',
        vehicle: 'Toyota Corolla · 65 CG 010',
        customer: 'Mert Kaya',
        period: '6 saat',
        amount: '₺1.176',
        status: 'Tamamlandı',
      },
    ],
  },
  notices: [
    {
      id: 'damage-1',
      title: 'Yeni hasar bildirimi',
      detail: '65 CG 010 · sağ arka tampon · inceleme bekliyor',
      tone: 'danger',
    },
    {
      id: 'maintenance-1',
      title: 'Bakım zamanı yaklaşıyor',
      detail: '65 CG 008 · 950 km sonra periyodik bakım',
      tone: 'warning',
    },
  ],
};

export const adminDashboard: DashboardData = {
  metrics: [
    { label: 'Aktif işletme', value: '12', tone: 'success' },
    { label: 'Onay bekleyen', value: '4', tone: 'warning' },
    { label: 'Toplam araç', value: '186' },
    { label: 'Aktif kiralama', value: '29' },
    { label: 'Aylık GMV', value: '₺2,48 Mn', trend: '+%18,1' },
    { label: 'Platform geliri', value: '₺372.600', tone: 'success' },
    { label: 'KYC inceleme', value: '17', tone: 'warning' },
    { label: 'Açık destek', value: '8', tone: 'danger' },
  ],
  primaryTable: {
    title: 'İşletme başvuruları',
    description: 'Onay ve belge kontrolü bekleyen rent-a-car işletmeleri',
    columns: [
      { key: 'business', label: 'İşletme' },
      { key: 'owner', label: 'Yetkili' },
      { key: 'city', label: 'Şehir' },
      { key: 'submitted', label: 'Başvuru' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: 'business-application-1',
        business: 'Van City Rent',
        owner: 'Serkan Demir',
        city: 'Van',
        submitted: 'Bugün 09:42',
        status: 'Belge kontrolü',
      },
      {
        id: 'business-application-2',
        business: 'Doğu Mobilite',
        owner: 'Ayşe Arslan',
        city: 'Erzurum',
        submitted: 'Dün 16:20',
        status: 'Finans onayı',
      },
    ],
  },
  notices: [
    {
      id: 'risk-1',
      title: 'Risk incelemesi',
      detail: '3 tekrarlı ödeme denemesi otomatik olarak engellendi.',
      tone: 'warning',
    },
    {
      id: 'system-1',
      title: 'Sağlayıcı durumu',
      detail: 'Ödeme, KYC, GPS ve keyless hesapları henüz bağlı değil.',
      tone: 'neutral',
    },
  ],
};

export const businessVehicles: VehicleRecord[] = [
  {
    id: 'clio-white',
    model: 'Renault Clio Touch 2024',
    plate: '65 CG 001',
    status: 'Müsait',
    location: 'İpekyolu / Van',
    hourlyPrice: '₺229',
    fuelLevel: '%78',
    galleryComplete: true,
  },
  {
    id: 'egea-white',
    model: 'Fiat Egea Urban 2023',
    plate: '65 CG 003',
    status: 'Rezerve',
    location: 'Beşyol / Van',
    hourlyPrice: '₺249',
    fuelLevel: '%64',
    galleryComplete: true,
  },
  {
    id: 'corolla-white',
    model: 'Toyota Corolla Dream 2024',
    plate: '65 CG 010',
    status: 'Kullanımda',
    location: 'Edremit / Van',
    hourlyPrice: '₺319',
    fuelLevel: '%51',
    galleryComplete: true,
  },
  {
    id: 'corsa-white',
    model: 'Opel Corsa Edition 2023',
    plate: '65 CG 007',
    status: 'Bakımda',
    location: 'Şabaniye / Van',
    hourlyPrice: '₺239',
    fuelLevel: '%39',
    galleryComplete: false,
  },
];

const genericTables: Record<string, PortalTable> = {
  bookings: businessDashboard.primaryTable,
  revenue: {
    title: 'Kazançlar',
    description: 'Komisyon ve işletme net ödemeleri ayrı izlenir.',
    columns: [
      { key: 'period', label: 'Dönem' },
      { key: 'gross', label: 'Brüt' },
      { key: 'commission', label: 'Komisyon' },
      { key: 'fee', label: 'Ödeme bedeli' },
      { key: 'net', label: 'Net ödeme' },
    ],
    rows: [
      {
        id: 'aug-2026',
        period: 'Ağustos 2026',
        gross: '₺184.760',
        commission: '₺27.714',
        fee: '₺5.138',
        net: '₺151.908',
      },
    ],
  },
  customers: {
    title: 'Müşteriler',
    description: 'Yalnızca işletmenizin araçlarını kiralayan kullanıcılar.',
    columns: [
      { key: 'name', label: 'Müşteri' },
      { key: 'rentals', label: 'Kiralama' },
      { key: 'lastRental', label: 'Son işlem' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: 'customer-1',
        name: 'Caner Aslan',
        rentals: '4',
        lastRental: 'Bugün',
        status: 'Doğrulanmış',
      },
    ],
  },
  damages: {
    title: 'Hasar bildirimleri',
    description: 'Başlangıç ve teslim fotoğraflarıyla karşılaştırmalı kayıt.',
    columns: [
      { key: 'vehicle', label: 'Araç' },
      { key: 'reported', label: 'Bildirim' },
      { key: 'area', label: 'Bölge' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: 'damage-1',
        vehicle: '65 CG 010',
        reported: 'Bugün 11:18',
        area: 'Sağ arka tampon',
        status: 'İnceleniyor',
      },
    ],
  },
  staff: {
    title: 'Ekip üyeleri',
    description: 'En az yetki ilkesiyle işletme rol yönetimi.',
    columns: [
      { key: 'name', label: 'Ad Soyad' },
      { key: 'role', label: 'Rol' },
      { key: 'lastSeen', label: 'Son erişim' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: 'staff-1',
        name: 'Mehmet Yıldız',
        role: 'İşletme Yöneticisi',
        lastSeen: '12 dk önce',
        status: 'Aktif',
      },
    ],
  },
};

export function businessSectionTable(section: string): PortalTable | null {
  return genericTables[section] ?? null;
}

export function adminSectionTable(section: string): PortalTable | null {
  const title = sectionLabels[section];
  if (!title) return null;
  return {
    title,
    description: 'Yetki, tenant ve audit kontrolleri backend seviyesinde uygulanır.',
    columns: [
      { key: 'record', label: 'Kayıt' },
      { key: 'owner', label: 'Sahip / Tenant' },
      { key: 'updated', label: 'Güncelleme' },
      { key: 'status', label: 'Durum' },
    ],
    rows: [
      {
        id: section + '-1',
        record: title + ' · CG-2026-001',
        owner: 'Van Premium Rent a Car',
        updated: 'Bugün 10:24',
        status: section === 'audit' ? 'Salt okunur' : 'İnceleniyor',
      },
      {
        id: section + '-2',
        record: title + ' · CG-2026-002',
        owner: 'CarGo Platform',
        updated: 'Dün 17:08',
        status: 'Aktif',
      },
    ],
  };
}

export const sectionLabels: Record<string, string> = {
  businesses: 'İşletmeler ve Başvurular',
  users: 'Kullanıcılar',
  vehicles: 'Platform Araçları',
  bookings: 'Rezervasyonlar',
  rentals: 'Kiralamalar',
  payments: 'Ödemeler ve Komisyonlar',
  verifications: 'Sürücü Doğrulamaları',
  support: 'Destek Talepleri',
  audit: 'Audit Logları',
};
