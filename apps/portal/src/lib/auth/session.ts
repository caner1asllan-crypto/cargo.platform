import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';

import type { PortalRole } from './roles';
import { portalSessionCookie } from './session-constants';
import { verifySessionToken, type PortalSession } from './session-token';

function sessionSecret(): string | null {
  const value = process.env.PORTAL_SESSION_SECRET?.trim();
  return value && value.length >= 32 ? value : null;
}

export async function readPortalSession(): Promise<PortalSession | null> {
  const secret = sessionSecret();
  if (!secret) return null;
  const cookieStore = await cookies();
  const token = cookieStore.get(portalSessionCookie)?.value;
  return token ? verifySessionToken(token, secret) : null;
}

export async function requirePortalRole(
  allowedRoles: readonly PortalRole[],
): Promise<PortalSession> {
  const session = await readPortalSession();
  if (!session) redirect('/login?reason=session');
  if (!allowedRoles.includes(session.role)) redirect('/forbidden');
  return session;
}
