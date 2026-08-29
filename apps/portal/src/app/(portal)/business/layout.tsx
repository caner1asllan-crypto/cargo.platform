import { PortalShell } from '@/components/portal-shell';
import { requirePortalRole } from '@/lib/auth/session';

const businessRoles = [
  'businessOwner',
  'businessManager',
  'businessStaff',
] as const;

export default async function BusinessLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  const session = await requirePortalRole(businessRoles);
  if (!session.businessId) {
    throw new Error('Business session is missing its tenant boundary.');
  }
  return (
    <PortalShell role={session.role} businessId={session.businessId}>
      {children}
    </PortalShell>
  );
}
