'use server';

import { cookies } from 'next/headers';
import { redirect } from 'next/navigation';

import { isPortalRole } from '@/lib/auth/roles';
import { portalSessionCookie } from '@/lib/auth/session-constants';
import { signSessionToken, type PortalSession } from '@/lib/auth/session-token';

const demoAccounts = {
  businessOwner: {
    sub: 'demo-business-owner',
    businessId: 'van-premium-rent',
    destination: '/business',
  },
  cargoAdmin: {
    sub: 'demo-cargo-admin',
    destination: '/admin',
  },
} as const;

export async function createDemoSession(formData: FormData): Promise<void> {
  if (process.env.CARGO_PORTAL_DEMO_MODE !== 'true') {
    redirect('/login?error=provider-required');
  }

  const roleValue = formData.get('role');
  if (typeof roleValue !== 'string' || !isPortalRole(roleValue)) {
    redirect('/login?error=invalid-role');
  }
  if (roleValue !== 'businessOwner' && roleValue !== 'cargoAdmin') {
    redirect('/login?error=invalid-role');
  }

  const secret = process.env.PORTAL_SESSION_SECRET?.trim();
  if (!secret || secret.length < 32) {
    redirect('/login?error=session-config');
  }

  const account = demoAccounts[roleValue];
  const now = Math.floor(Date.now() / 1000);
  const session: PortalSession = {
    sub: account.sub,
    role: roleValue,
    issuedAt: now,
    expiresAt: now + 60 * 60 * 8,
    ...('businessId' in account
      ? { businessId: account.businessId }
      : {}),
  };

  const cookieStore = await cookies();
  cookieStore.set(
    portalSessionCookie,
    signSessionToken(session, secret),
    {
      httpOnly: true,
      secure: process.env.NODE_ENV === 'production',
      sameSite: 'lax',
      path: '/',
      maxAge: 60 * 60 * 8,
    },
  );
  redirect(account.destination);
}

export async function destroyPortalSession(): Promise<void> {
  const cookieStore = await cookies();
  cookieStore.delete(portalSessionCookie);
  redirect('/');
}
