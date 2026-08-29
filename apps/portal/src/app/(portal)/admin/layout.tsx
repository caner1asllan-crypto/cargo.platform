import { PortalShell } from '@/components/portal-shell';
import { requirePortalRole } from '@/lib/auth/session';

const cargoRoles = ['cargoAdmin', 'cargoSupport', 'cargoFinance'] as const;

export default async function AdminLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  const session = await requirePortalRole(cargoRoles);
  return <PortalShell role={session.role}>{children}</PortalShell>;
}
