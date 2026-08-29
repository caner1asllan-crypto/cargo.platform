import type { SupabaseClient } from 'npm:@supabase/supabase-js@2';

const baseHeaders = {
  'Content-Type': 'application/json; charset=utf-8',
  'Cache-Control': 'no-store',
  'X-Content-Type-Options': 'nosniff',
  'X-Frame-Options': 'DENY',
  'Referrer-Policy': 'no-referrer',
};

function allowedOrigin(request: Request): string | null {
  const origin = request.headers.get('origin');
  if (!origin) return '*';
  const configured = Deno.env.get('PORTAL_ORIGIN')?.trim();
  return configured && origin === configured ? origin : null;
}

export function jsonResponse(
  request: Request,
  status: number,
  body: unknown,
): Response {
  const origin = allowedOrigin(request);
  const headers = new Headers(baseHeaders);
  if (origin) {
    headers.set('Access-Control-Allow-Origin', origin);
    headers.set('Vary', 'Origin');
  }
  return new Response(JSON.stringify(body), { status, headers });
}

export function preflightResponse(request: Request): Response {
  const origin = allowedOrigin(request);
  if (!origin) return jsonResponse(request, 403, errorBody('origin_forbidden'));
  const headers = new Headers(baseHeaders);
  headers.set('Access-Control-Allow-Origin', origin);
  headers.set('Access-Control-Allow-Headers', 'authorization, content-type, idempotency-key');
  headers.set('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  headers.set('Access-Control-Max-Age', '600');
  headers.set('Vary', 'Origin');
  return new Response(null, { status: 204, headers });
}

export function originIsAllowed(request: Request): boolean {
  return allowedOrigin(request) !== null;
}

export function errorBody(code: string, message = 'Request failed.') {
  return { error: { code, message } };
}

export async function readJson(
  request: Request,
  maximumBytes = 32_768,
): Promise<Record<string, unknown>> {
  const contentType = request.headers.get('content-type') ?? '';
  if (!contentType.toLowerCase().startsWith('application/json')) {
    throw new ApiInputError('unsupported_media_type', 415);
  }
  const contentLength = Number(request.headers.get('content-length') ?? '0');
  if (Number.isFinite(contentLength) && contentLength > maximumBytes) {
    throw new ApiInputError('payload_too_large', 413);
  }
  const text = await request.text();
  if (new TextEncoder().encode(text).byteLength > maximumBytes) {
    throw new ApiInputError('payload_too_large', 413);
  }
  try {
    const value = JSON.parse(text) as unknown;
    if (!value || typeof value !== 'object' || Array.isArray(value)) {
      throw new Error('invalid');
    }
    return value as Record<string, unknown>;
  } catch {
    throw new ApiInputError('malformed_json', 400);
  }
}

export class ApiInputError extends Error {
  constructor(
    readonly code: string,
    readonly status: number,
    message = 'Request could not be processed.',
  ) {
    super(message);
    this.name = 'ApiInputError';
  }
}

export async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    'SHA-256',
    new TextEncoder().encode(value),
  );
  return [...new Uint8Array(digest)]
    .map((part) => part.toString(16).padStart(2, '0'))
    .join('');
}

export async function enforceRateLimit(
  serviceClient: SupabaseClient,
  identity: string,
  operation: string,
  maximumRequests: number,
  windowSeconds: number,
): Promise<void> {
  const keyHash = await sha256(identity);
  const { data, error } = await serviceClient.rpc('consume_rate_limit', {
    p_key_hash: keyHash,
    p_operation: operation,
    p_max_requests: maximumRequests,
    p_window_seconds: windowSeconds,
  });
  if (error) throw new ApiInputError('rate_limit_unavailable', 503);
  if (data !== true) throw new ApiInputError('rate_limit_exceeded', 429);
}

export function requiredIdempotencyKey(request: Request): string {
  const key = request.headers.get('idempotency-key')?.trim() ?? '';
  if (key.length < 16 || key.length > 128) {
    throw new ApiInputError('invalid_idempotency_key', 400);
  }
  return key;
}

export function requiredString(
  value: unknown,
  field: string,
  maximumLength = 160,
): string {
  if (typeof value !== 'string') {
    throw new ApiInputError('invalid_' + field, 400);
  }
  const normalized = value.trim();
  if (!normalized || normalized.length > maximumLength) {
    throw new ApiInputError('invalid_' + field, 400);
  }
  return normalized;
}
