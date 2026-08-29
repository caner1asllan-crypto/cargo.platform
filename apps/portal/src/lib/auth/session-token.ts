import { createHmac, timingSafeEqual } from 'node:crypto';

import { isPortalRole, type PortalRole } from './roles.ts';

export type PortalSession = {
  sub: string;
  role: PortalRole;
  businessId?: string;
  issuedAt: number;
  expiresAt: number;
};

function assertSecret(secret: string): void {
  if (secret.length < 32) {
    throw new Error('PORTAL_SESSION_SECRET must be at least 32 characters.');
  }
}

function signatureFor(payload: string, secret: string): string {
  return createHmac('sha256', secret).update(payload).digest('base64url');
}

function signaturesMatch(expected: string, actual: string): boolean {
  const expectedBuffer = Buffer.from(expected);
  const actualBuffer = Buffer.from(actual);
  return (
    expectedBuffer.length === actualBuffer.length &&
    timingSafeEqual(expectedBuffer, actualBuffer)
  );
}

export function signSessionToken(
  session: PortalSession,
  secret: string,
): string {
  assertSecret(secret);
  const payload = Buffer.from(JSON.stringify(session)).toString('base64url');
  return payload + '.' + signatureFor(payload, secret);
}

export function verifySessionToken(
  token: string,
  secret: string,
  nowSeconds = Math.floor(Date.now() / 1000),
): PortalSession | null {
  try {
    assertSecret(secret);
    const [payload, signature, extra] = token.split('.');
    if (!payload || !signature || extra !== undefined) return null;
    if (!signaturesMatch(signatureFor(payload, secret), signature)) return null;

    const parsed = JSON.parse(
      Buffer.from(payload, 'base64url').toString('utf8'),
    ) as Partial<PortalSession>;
    if (
      typeof parsed.sub !== 'string' ||
      typeof parsed.role !== 'string' ||
      !isPortalRole(parsed.role) ||
      typeof parsed.issuedAt !== 'number' ||
      typeof parsed.expiresAt !== 'number' ||
      parsed.expiresAt <= nowSeconds ||
      parsed.issuedAt > nowSeconds + 60
    ) {
      return null;
    }
    if (
      parsed.businessId !== undefined &&
      typeof parsed.businessId !== 'string'
    ) {
      return null;
    }
    return parsed as PortalSession;
  } catch {
    return null;
  }
}
