import assert from 'node:assert/strict';
import test from 'node:test';

import {
  signSessionToken,
  verifySessionToken,
  type PortalSession,
} from '../src/lib/auth/session-token.ts';

const secret = 'cargo-test-session-secret-32-characters-minimum';

const session: PortalSession = {
  sub: 'business-user-1',
  role: 'businessOwner',
  businessId: 'business-1',
  issuedAt: 100,
  expiresAt: 200,
};

test('valid session token verifies', () => {
  const token = signSessionToken(session, secret);
  assert.deepEqual(verifySessionToken(token, secret, 150), session);
});

test('tampered and expired sessions fail closed', () => {
  const token = signSessionToken(session, secret);
  assert.equal(verifySessionToken(token + 'x', secret, 150), null);
  assert.equal(verifySessionToken(token, secret, 201), null);
});

test('wrong secret cannot authorize a session', () => {
  const token = signSessionToken(session, secret);
  assert.equal(
    verifySessionToken(token, 'another-secure-session-secret-32-characters', 150),
    null,
  );
});
