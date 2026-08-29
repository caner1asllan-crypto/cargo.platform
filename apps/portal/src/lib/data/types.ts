export type DashboardMetric = {
  label: string;
  value: string;
  trend?: string;
  tone?: 'default' | 'success' | 'warning' | 'danger';
};

export type TableColumn = {
  key: string;
  label: string;
};

export type TableRow = {
  id: string;
  [key: string]: string;
};

export type PortalTable = {
  title: string;
  description: string;
  columns: TableColumn[];
  rows: TableRow[];
};

export type VehicleRecord = {
  id: string;
  model: string;
  plate: string;
  status: 'Müsait' | 'Rezerve' | 'Kullanımda' | 'Bakımda' | 'Çevrimdışı';
  location: string;
  hourlyPrice: string;
  fuelLevel: string;
  galleryComplete: boolean;
};

export type DashboardData = {
  metrics: DashboardMetric[];
  primaryTable: PortalTable;
  notices: Array<{
    id: string;
    title: string;
    detail: string;
    tone: 'success' | 'warning' | 'danger' | 'neutral';
  }>;
};
