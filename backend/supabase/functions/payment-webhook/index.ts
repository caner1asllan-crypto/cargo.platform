import {
  ApiInputError,
  errorBody,
  jsonResponse,
  sha256,
} from '../_shared/http.ts';
import { serviceClient } from '../_shared/supabase.ts';

type StandardPaymentEvent = {
  eventId: string;
  providerReference: string;
  status: 'processing' | 'succeeded' | 'failed' | 'refunded';
  failureCode?: string;
};

Deno.serve(async (request) => {
  if (request.method !== 'POST') {
    return jsonResponse(request, 405, errorBody('method_not_allowed'));
  }

  try {
    const secret = Deno.env.get('PAYMENT_WEBHOOK_SECRET')?.trim();
    const provider = Deno.env.get('PAYMENT_PROVIDER')?.trim();
    if (!secret || !provider) {
      throw new ApiInputError('payment_provider_required', 503);
    }

    const rawBody = await request.text();
    if (new TextEncoder().encode(rawBody).byteLength > 65_536) {
      throw new ApiInputError('payload_too_large', 413);
    }
    const suppliedSignature =
      request.headers.get('x-cargo-signature')?.trim() ?? '';
    if (!(await validSignature(rawBody, suppliedSignature, secret))) {
      throw new ApiInputError('invalid_webhook_signature', 401);
    }

    const event = parseEvent(rawBody);
    const digest = await sha256(rawBody);
    const client = serviceClient();
    const { error } = await client.rpc('apply_payment_event', {
      p_provider: provider,
      p_provider_event_id: event.eventId,
      p_provider_reference: event.providerReference,
      p_new_status: event.status,
      p_payload_digest: digest,
      p_failure_code: event.failureCode ?? null,
    });
    if (error) throw new ApiInputError('payment_event_rejected', 409);

    return jsonResponse(request, 200, { data: { accepted: true } });
  } catch (error) {
    if (error instanceof ApiInputError) {
      return jsonResponse(request, error.status, errorBody(error.code));
    }
    return jsonResponse(request, 500, errorBody('internal_error'));
  }
});

async function validSignature(
  payload: string,
  suppliedHex: string,
  secret: string,
): Promise<boolean> {
  if (!/^[a-f0-9]{64}$/i.test(suppliedHex)) return false;
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const expected = new Uint8Array(
    await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(payload)),
  );
  const supplied = Uint8Array.from(
    suppliedHex.match(/.{2}/g)!.map((part) => Number.parseInt(part, 16)),
  );
  if (expected.length !== supplied.length) return false;
  let difference = 0;
  for (let index = 0; index < expected.length; index += 1) {
    difference |= expected[index] ^ supplied[index];
  }
  return difference === 0;
}

function parseEvent(rawBody: string): StandardPaymentEvent {
  let value: unknown;
  try {
    value = JSON.parse(rawBody);
  } catch {
    throw new ApiInputError('malformed_json', 400);
  }
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    throw new ApiInputError('invalid_payment_event', 400);
  }
  const event = value as Record<string, unknown>;
  const statuses = new Set(['processing', 'succeeded', 'failed', 'refunded']);
  if (
    typeof event.eventId !== 'string' ||
    typeof event.providerReference !== 'string' ||
    typeof event.status !== 'string' ||
    !statuses.has(event.status)
  ) {
    throw new ApiInputError('invalid_payment_event', 400);
  }
  return {
    eventId: event.eventId,
    providerReference: event.providerReference,
    status: event.status as StandardPaymentEvent['status'],
    ...(typeof event.failureCode === 'string'
      ? { failureCode: event.failureCode }
      : {}),
  };
}
