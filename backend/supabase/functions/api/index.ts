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
const packages = new Set([
  'oneHour',
  'threeHours',
  'sixHours',
  'twentyFourHours',
]);
const reservationTypes = new Set(['instant', 'scheduled', 'multiDay']);

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return preflightResponse(request);
  if (!originIsAllowed(request)) {
    return jsonResponse(request, 403, errorBody('origin_forbidden'));
  }

  try {
    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname.endsWith('/health')) {
      return jsonResponse(request, 200, {
        data: {
          service: 'cargo-api',
          status: 'ready',
          providers: {
            payment: 'requires_provider',
            kyc: 'requires_provider',
            gps: 'requires_provider',
            keyless: 'requires_provider',
          },
        },
      });
    }

    const client = userClient(request);
    const user = await authenticatedUser(client);
    const service = serviceClient();

    if (request.method === 'GET' && url.pathname.endsWith('/v1/vehicles')) {
      await enforceRateLimit(service, user.id, 'vehicles:list', 120, 60);
      const { data, error } = await client
        .from('vehicles')
        .select(
          'id,business_id,brand,model,trim,model_year,plate,color,transmission,fuel_type,segment,status,fuel_level,keyless_available,vehicle_locations(latitude,longitude,recorded_at),vehicle_pricing(*)',
        )
        .eq('status', 'available')
        .is('deleted_at', null)
        .not('published_at', 'is', null)
        .limit(250);
      if (error) throw new ApiInputError('vehicle_query_failed', 502);
      return jsonResponse(request, 200, { data });
    }

    if (request.method === 'GET' && url.pathname.endsWith('/v2/zones')) {
      await enforceRateLimit(service, user.id, 'zones:list', 120, 60);
      const { data, error } = await client
        .from('cargo_zones')
        .select(
          'id,city_id,name,geojson,pickup_allowed,dropoff_allowed,capacity,operating_hours,extra_fee_minor,provider_restrictions,cities!inner(slug,name,active)',
        )
        .eq('active', true)
        .eq('cities.active', true)
        .order('name');
      if (error) throw new ApiInputError('zone_query_failed', 502);
      return jsonResponse(request, 200, { data });
    }

    const rentalContextMatch = url.pathname.match(
      /\/v2\/vehicles\/([0-9a-f-]{36})\/rental-context$/i,
    );
    if (request.method === 'GET' && rentalContextMatch) {
      await enforceRateLimit(service, user.id, 'vehicle:context', 120, 60);
      const vehicleId = requiredUuid(rentalContextMatch[1], 'vehicle_id');
      const from = url.searchParams.get('from') ?? new Date().toISOString();
      const to =
        url.searchParams.get('to') ??
        new Date(Date.now() + 31 * 86_400_000).toISOString();
      const [defects, availability, pricing] = await Promise.all([
        client
          .from('vehicle_defects')
          .select(
            'id,area,description,observed_at,vehicle_defect_images(id,object_path,captured_at)',
          )
          .eq('vehicle_id', vehicleId)
          .eq('is_current', true)
          .order('observed_at', { ascending: false }),
        client
          .from('vehicle_availability_blocks')
          .select('id,status,start_at,end_at,reason')
          .eq('vehicle_id', vehicleId)
          .lt('start_at', requiredDate(to, 'to').toISOString())
          .gt('end_at', requiredDate(from, 'from').toISOString())
          .order('start_at'),
        client
          .from('vehicle_pricing')
          .select('*')
          .eq('vehicle_id', vehicleId)
          .lte('active_from', new Date().toISOString())
          .order('active_from', { ascending: false })
          .limit(1),
      ]);
      if (defects.error || availability.error || pricing.error) {
        throw new ApiInputError('vehicle_context_query_failed', 502);
      }
      return jsonResponse(request, 200, {
        data: {
          defects: defects.data,
          availability: availability.data,
          pricing: pricing.data?.[0] ?? null,
        },
      });
    }

    if (request.method === 'POST' && url.pathname.endsWith('/v2/bookings')) {
      await enforceRateLimit(service, user.id, 'booking:create:v2', 12, 60);
      const body = await readJson(request);
      const reservationType = requiredString(
        body.reservationType,
        'reservation_type',
        16,
      );
      if (!reservationTypes.has(reservationType)) {
        throw new ApiInputError('invalid_reservation_type', 400);
      }
      const startAt = requiredDate(body.startAt, 'start_at');
      const endAt = requiredDate(body.endAt, 'end_at');
      const { data, error } = await client.rpc('create_booking_v2_atomic', {
        p_vehicle_id: requiredUuid(body.vehicleId, 'vehicle_id'),
        p_reservation_type: reservationType,
        p_start_at: startAt.toISOString(),
        p_end_at: endAt.toISOString(),
        p_idempotency_key: requiredIdempotencyKey(request),
      });
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'booking_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 201, { data });
    }

    if (request.method === 'POST' && url.pathname.endsWith('/v2/pickup')) {
      await enforceRateLimit(service, user.id, 'rental:pickup', 12, 60);
      const body = await readJson(request);
      const { data, error } = await client.rpc('begin_pickup_v2', {
        p_booking_id: requiredUuid(body.bookingId, 'booking_id'),
      });
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'pickup_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 200, { data });
    }

    const v2RentalAction = url.pathname.match(
      /\/v2\/rentals\/(start|extend|return)$/,
    )?.[1];
    if (request.method === 'POST' && v2RentalAction) {
      await enforceRateLimit(
        service,
        user.id,
        'rental:' + v2RentalAction,
        20,
        60,
      );
      const body = await readJson(request);
      const rentalId = requiredUuid(body.rentalId, 'rental_id');
      const rpc =
        v2RentalAction === 'start'
          ? {
              name: 'start_rental_v2',
              parameters: { p_rental_id: rentalId },
            }
          : v2RentalAction === 'extend'
            ? {
                name: 'extend_rental_v2',
                parameters: {
                  p_rental_id: rentalId,
                  p_requested_end_at: requiredDate(
                    body.requestedEndAt,
                    'requested_end_at',
                  ).toISOString(),
                },
              }
            : {
                name: 'request_return_v2',
                parameters: {
                  p_rental_id: rentalId,
                  p_latitude: requiredCoordinate(body.latitude, 'latitude', 90),
                  p_longitude: requiredCoordinate(
                    body.longitude,
                    'longitude',
                    180,
                  ),
                },
              };
      const { data, error } = await client.rpc(rpc.name, rpc.parameters);
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'rental_action_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 200, { data });
    }

    if (request.method === 'POST' && url.pathname.endsWith('/v1/bookings')) {
      await enforceRateLimit(service, user.id, 'booking:create', 12, 60);
      const body = await readJson(request);
      const vehicleId = requiredUuid(body.vehicleId, 'vehicle_id');
      const pricingPackage = requiredString(body.package, 'package', 32);
      if (!packages.has(pricingPackage)) {
        throw new ApiInputError('invalid_pricing_package', 400);
      }
      const startAt = requiredDate(body.startAt, 'start_at');
      const idempotencyKey = requiredIdempotencyKey(request);
      const { data, error } = await client.rpc('create_booking_atomic', {
        p_vehicle_id: vehicleId,
        p_package: pricingPackage,
        p_start_at: startAt.toISOString(),
        p_idempotency_key: idempotencyKey,
      });
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'booking_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 201, { data });
    }

    if (
      request.method === 'POST' &&
      url.pathname.endsWith('/v1/payment-attempts')
    ) {
      await enforceRateLimit(service, user.id, 'payment:create', 8, 60);
      if (!Deno.env.get('PAYMENT_PROVIDER')?.trim()) {
        throw new ApiInputError('payment_provider_required', 503);
      }
      const body = await readJson(request);
      const bookingId = requiredUuid(body.bookingId, 'booking_id');
      const methodId =
        body.paymentMethodId == null
          ? null
          : requiredUuid(body.paymentMethodId, 'payment_method_id');
      const idempotencyKey = requiredIdempotencyKey(request);
      const { data, error } = await client.rpc('create_payment_attempt', {
        p_booking_id: bookingId,
        p_payment_method_id: methodId,
        p_provider: Deno.env.get('PAYMENT_PROVIDER'),
        p_idempotency_key: idempotencyKey,
      });
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'payment_attempt_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 201, { data });
    }

    if (
      request.method === 'POST' &&
      url.pathname.endsWith('/v1/rental-transitions')
    ) {
      await enforceRateLimit(service, user.id, 'rental:transition', 20, 60);
      const body = await readJson(request);
      const rentalId = requiredUuid(body.rentalId, 'rental_id');
      const target = requiredString(body.target, 'target', 32);
      const { data, error } = await client.rpc('transition_rental', {
        p_rental_id: rentalId,
        p_target: target,
      });
      if (error) {
        throw new ApiInputError(
          safeDatabaseCode(error.message, 'rental_transition_failed'),
          error.code === '42501' ? 403 : 409,
        );
      }
      return jsonResponse(request, 200, { data });
    }

    if (
      request.method === 'POST' &&
      url.pathname.endsWith('/v1/business-applications')
    ) {
      await enforceRateLimit(service, user.id, 'business:apply', 3, 86_400);
      throw new ApiInputError('business_verification_provider_required', 503);
    }

    return jsonResponse(request, 404, errorBody('not_found'));
  } catch (error) {
    if (error instanceof AuthenticationError) {
      return jsonResponse(request, 401, errorBody('unauthorized'));
    }
    if (error instanceof ApiInputError) {
      return jsonResponse(
        request,
        error.status,
        errorBody(error.code, error.message),
      );
    }
    return jsonResponse(request, 500, errorBody('internal_error'));
  }
});

function requiredUuid(value: unknown, field: string): string {
  const parsed = requiredString(value, field, 36);
  if (!uuidPattern.test(parsed)) {
    throw new ApiInputError('invalid_' + field, 400);
  }
  return parsed;
}

function requiredDate(value: unknown, field: string): Date {
  const parsed = requiredString(value, field, 64);
  const date = new Date(parsed);
  if (Number.isNaN(date.valueOf())) {
    throw new ApiInputError('invalid_' + field, 400);
  }
  return date;
}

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

function safeDatabaseCode(message: string, fallback: string): string {
  const allowed = [
    'driver_verification_required',
    'vehicle_unavailable',
    'pricing_unavailable',
    'invalid_booking_state',
    'payment_method_not_found',
    'invalid_rental_transition',
    'return_inspection_required',
    'forbidden',
    'invalid_booking_range',
    'reservation_advance_limit',
    'maximum_rental_duration',
    'vehicle_availability_blocked',
    'pickup_window_inactive',
    'payment_required',
    'invalid_rental_state',
    'invalid_extension',
    'extension_blocked_by_next_booking',
    'dropoff_zone_required',
    'access_authorization_failed',
    'vehicle_proximity_required',
    'vehicle_not_safely_parked',
  ];
  return allowed.find((code) => message.includes(code)) ?? fallback;
}
