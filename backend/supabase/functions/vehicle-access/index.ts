import {
  ApiInputError,
  enforceRateLimit,
  errorBody,
  jsonResponse,
  originIsAllowed,
  preflightResponse,
  readJson,
  requiredIdempotencyKey,
  requiredString,
} from '../_shared/http.ts';
import {
  authenticatedUser,
  AuthenticationError,
  serviceClient,
  userClient,
} from '../_shared/supabase.ts';

const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return preflightResponse(request);
  if (!originIsAllowed(request)) {
    return jsonResponse(request, 403, errorBody('origin_forbidden'));
  }
  if (request.method !== 'POST') {
    return jsonResponse(request, 405, errorBody('method_not_allowed'));
  }

  try {
    const connectorUrl = Deno.env.get('KEYLESS_CONNECTOR_URL')?.trim();
    const connectorToken = Deno.env.get('KEYLESS_CONNECTOR_TOKEN')?.trim();
    if (!connectorUrl || !connectorToken) {
      throw new ApiInputError('keyless_provider_required', 503);
    }

    const client = userClient(request);
    const user = await authenticatedUser(client);
    const service = serviceClient();
    await enforceRateLimit(service, user.id, 'vehicle:access', 8, 60);

    const body = await readJson(request, 8_192);
    const rentalId = requiredString(body.rentalId, 'rental_id', 36);
    if (!uuidPattern.test(rentalId)) {
      throw new ApiInputError('invalid_rental_id', 400);
    }
    const command = requiredString(body.command, 'command', 16);
    if (command !== 'unlock' && command !== 'lock') {
      throw new ApiInputError('invalid_vehicle_command', 400);
    }
    const latitude = requiredCoordinate(body.latitude, 'latitude', 90);
    const longitude = requiredCoordinate(body.longitude, 'longitude', 180);
    const idempotencyKey = requiredIdempotencyKey(request);

    const { error: authorizationError } = await client.rpc(
      'authorize_vehicle_access_v2',
      {
        p_rental_id: rentalId,
        p_latitude: latitude,
        p_longitude: longitude,
        p_command: command,
      },
    );
    if (authorizationError) {
      throw new ApiInputError(
        safeAccessCode(authorizationError.message),
        authorizationError.code === '42501' ? 403 : 409,
      );
    }

    const { data: rental, error } = await service
      .from('rentals')
      .select(
        'id,user_id,status,vehicle_id,vehicles!inner(keyless_available,keyless_provider_id)',
      )
      .eq('id', rentalId)
      .eq('user_id', user.id)
      .single();
    if (error || !rental) throw new ApiInputError('rental_not_found', 404);
    if (!['vehicleReady', 'active', 'returnPending'].includes(rental.status)) {
      throw new ApiInputError('invalid_rental_state', 409);
    }

    const vehicle = Array.isArray(rental.vehicles)
      ? rental.vehicles[0]
      : rental.vehicles;
    if (!vehicle?.keyless_available || !vehicle.keyless_provider_id) {
      throw new ApiInputError('keyless_not_available', 409);
    }

    const response = await fetch(new URL('/commands', connectorUrl), {
      method: 'POST',
      headers: {
        Authorization: 'Bearer ' + connectorToken,
        'Content-Type': 'application/json',
        'Idempotency-Key': idempotencyKey,
      },
      body: JSON.stringify({
        providerVehicleId: vehicle.keyless_provider_id,
        command,
        correlationId: crypto.randomUUID(),
      }),
      signal: AbortSignal.timeout(10_000),
    });
    if (!response.ok) {
      throw new ApiInputError('vehicle_connection_failed', 502);
    }

    return jsonResponse(request, 200, {
      data: { state: command === 'unlock' ? 'unlocked' : 'locked' },
    });
  } catch (error) {
    if (error instanceof AuthenticationError) {
      return jsonResponse(request, 401, errorBody('unauthorized'));
    }
    if (error instanceof ApiInputError) {
      return jsonResponse(request, error.status, errorBody(error.code));
    }
    return jsonResponse(request, 500, errorBody('internal_error'));
  }
});

function requiredCoordinate(
  value: unknown,
  field: string,
  maximumAbsoluteValue: number,
): number {
  if (
    typeof value !== 'number' ||
    !Number.isFinite(value) ||
    Math.abs(value) > maximumAbsoluteValue
  ) {
    throw new ApiInputError('invalid_' + field, 400);
  }
  return value;
}

function safeAccessCode(message: string): string {
  const allowed = [
    'driver_verification_required',
    'access_authorization_failed',
    'pickup_window_inactive',
    'keyless_not_available',
    'vehicle_not_safely_parked',
    'vehicle_proximity_required',
    'invalid_rental_state',
    'rental_not_found',
  ];
  return (
    allowed.find((code) => message.includes(code)) ??
    'vehicle_access_not_authorized'
  );
}
