import 'package:cargo_mobile/data/data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('API client requires HTTPS outside local development', () {
    expect(
      () => CargoApiClient(
        baseUrl: 'http://api.example.com/',
        transport: _FakeTransport(),
      ),
      throwsArgumentError,
    );
  });

  test(
    'API client sends auth and idempotency headers and decodes data',
    () async {
      final transport = _FakeTransport();
      final client = CargoApiClient(
        baseUrl: 'https://api.example.com/',
        transport: transport,
      );

      final value = await client.request<String>(
        method: ApiMethod.post,
        path: 'v1/bookings',
        accessToken: 'demo-access-token',
        idempotencyKey: 'booking-operation-0001',
        body: const <String, Object>{'vehicleId': 'vehicle-1'},
        decodeData: (data) => (data! as Map<String, dynamic>)['id']! as String,
      );

      expect(value, 'booking-1');
      expect(transport.lastRequest?.uri.path, '/v1/bookings');
      expect(
        transport.lastRequest?.headers['Authorization'],
        'Bearer demo-access-token',
      );
      expect(
        transport.lastRequest?.headers['Idempotency-Key'],
        'booking-operation-0001',
      );
    },
  );

  test('API client exposes safe server error codes', () async {
    final client = CargoApiClient(
      baseUrl: 'https://api.example.com/',
      transport: _FakeTransport(
        statusCode: 409,
        body:
            '{"error":{"code":"vehicle_unavailable","message":"Araç müsait değil."}}',
      ),
    );

    await expectLater(
      client.request<Object?>(
        method: ApiMethod.post,
        path: 'v1/bookings',
        accessToken: 'demo-access-token',
        decodeData: (data) => data,
      ),
      throwsA(
        isA<CargoApiException>()
            .having((error) => error.code, 'code', 'vehicle_unavailable')
            .having((error) => error.statusCode, 'statusCode', 409),
      ),
    );
  });
}

class _FakeTransport implements ApiTransport {
  _FakeTransport({
    this.statusCode = 201,
    this.body = '{"data":{"id":"booking-1"}}',
  });

  final int statusCode;
  final String body;
  ApiTransportRequest? lastRequest;

  @override
  Future<ApiTransportResponse> send(ApiTransportRequest request) async {
    lastRequest = request;
    return ApiTransportResponse(statusCode: statusCode, body: body);
  }
}
