import 'server-only';

export class PortalApiError extends Error {
  constructor(
    message: string,
    readonly status: number,
    readonly code: string,
  ) {
    super(message);
    this.name = 'PortalApiError';
  }
}

type ApiOptions = {
  accessToken: string;
  method?: 'GET' | 'POST' | 'PATCH' | 'DELETE';
  body?: unknown;
  idempotencyKey?: string;
};

export async function portalApiFetch<T>(
  path: string,
  options: ApiOptions,
): Promise<T> {
  const baseUrl = process.env.API_BASE_URL?.trim();
  if (!baseUrl) {
    throw new PortalApiError(
      'Production API is not configured.',
      503,
      'api_not_configured',
    );
  }
  if (!options.accessToken.trim()) {
    throw new PortalApiError('Authentication required.', 401, 'unauthorized');
  }

  const headers = new Headers({
    Accept: 'application/json',
    Authorization: 'Bearer ' + options.accessToken,
  });
  if (options.body !== undefined) headers.set('Content-Type', 'application/json');
  if (options.idempotencyKey) {
    headers.set('Idempotency-Key', options.idempotencyKey);
  }

  const response = await fetch(new URL(path, baseUrl), {
    method: options.method ?? 'GET',
    headers,
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
    cache: 'no-store',
    signal: AbortSignal.timeout(10_000),
  });

  const payload = (await response.json().catch(() => null)) as
    | { data?: T; error?: { code?: string; message?: string } }
    | null;
  if (!response.ok) {
    throw new PortalApiError(
      payload?.error?.message ?? 'Request failed.',
      response.status,
      payload?.error?.code ?? 'request_failed',
    );
  }
  if (!payload || payload.data === undefined) {
    throw new PortalApiError('Invalid API response.', 502, 'invalid_response');
  }
  return payload.data;
}
