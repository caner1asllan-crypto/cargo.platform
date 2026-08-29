import 'server-only';

import { redirect } from 'next/navigation';

import {
  hasPermission,
  isBusinessRole,
  isCargoRole,
  type Permission,
} from './roles';
import { readPortalSession } from './session';
import type { PortalSession } from './session-token';

export type BusinessPortalSession = PortalSession & { businessId: string };

/**
 * This is a portal route guard, not the source of backend authority.
 * Every production API request must repeat role, tenant and ownership checks.
 */
export async function requirePortalPermission(
  permission: Permission,
): Promise<PortalSession> {
  const session = await readPortalSession();
  if (!session) redirect('/login?reason=session');
  if (!hasPermission(session.role, permission)) redirect('/forbidden');
  return session;
}

export async function requireBusinessPermission(
  permission: Permission,
): Promise<BusinessPortalSession> {
  const session = await requirePortalPermission(permission);
  if (!isBusinessRole(session.role) || !session.businessId) {
    redirect('/forbidden');
  }
  return session as BusinessPortalSession;
}

export async function requireCargoPermission(
  permission: Permission,
): Promise<PortalSession> {
  const session = await requirePortalPermission(permission);
  if (!isCargoRole(session.role)) redirect('/forbidden');
  return session;
}
