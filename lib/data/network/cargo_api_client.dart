import 'dart:convert';

enum ApiMethod { get, post, patch, delete }

class ApiTransportRequest {
  const ApiTransportRequest({
    required this.method,
    required this.uri,
    required this.headers,
    this.body,
    this.timeout = const Duration(seconds: 10),
  });

  final ApiMethod method;
  final Uri uri;
  final Map<String, String> headers;
  final String? body;
  final Duration timeout;
}

class ApiTransportResponse {
  const ApiTransportResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

/// Platform transport boundary. Mobile implementations can use an HTTP package
/// while tests can provide an in-memory transport.
abstract interface class ApiTransport {
  Future<ApiTransportResponse> send(ApiTransportRequest request);
}

class CargoApiException implements Exception {
  const CargoApiException(this.code, this.statusCode, this.message);

  final String code;
  final int statusCode;
  final String message;

  @override
  String toString() => 'CargoApiException($code, $statusCode)';
}

/// Small typed-envelope client shared by future real repository adapters.
///
/// Access tokens come from the Auth provider at call time. Private provider
/// credentials never belong in this client or in dart-defines.
class CargoApiClient {
  CargoApiClient({
    required String baseUrl,
    required this.transport,
    this.timeout = const Duration(seconds: 10),
  }) : baseUri = _validatedBaseUri(baseUrl);

  final Uri baseUri;
  final ApiTransport transport;
  final Duration timeout;

  Future<T> request<T>({
    required ApiMethod method,
    required String path,
    required String accessToken,
    required T Function(Object? data) decodeData,
    Object? body,
    String? idempotencyKey,
  }) async {
    if (accessToken.trim().isEmpty) {
      throw const CargoApiException(
        'unauthorized',
        401,
        'Oturum doğrulaması gerekiyor.',
      );
    }
    final headers = <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer ${accessToken.trim()}',
      if (body != null) 'Content-Type': 'application/json',
      'Idempotency-Key': ?idempotencyKey,
    };
    final response = await transport.send(
      ApiTransportRequest(
        method: method,
        uri: baseUri.resolve(path),
        headers: Map<String, String>.unmodifiable(headers),
        body: body == null ? null : jsonEncode(body),
        timeout: timeout,
      ),
    );
    final payload = _decodeObject(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload?['error'];
      final errorMap = error is Map<String, Object?> ? error : null;
      throw CargoApiException(
        errorMap?['code'] as String? ?? 'request_failed',
        response.statusCode,
        errorMap?['message'] as String? ?? 'İşlem tamamlanamadı.',
      );
    }
    if (payload == null || !payload.containsKey('data')) {
      throw const CargoApiException(
        'invalid_response',
        502,
        'Sunucu yanıtı geçersiz.',
      );
    }
    return decodeData(payload['data']);
  }

  static Uri _validatedBaseUri(String value) {
    final uri = Uri.tryParse(value.trim());
    final isLocal = uri?.host == 'localhost' || uri?.host == '127.0.0.1';
    if (uri == null ||
        !uri.hasScheme ||
        !uri.hasAuthority ||
        (uri.scheme != 'https' && !isLocal)) {
      throw ArgumentError.value(value, 'baseUrl', 'HTTPS API URL is required.');
    }
    return uri;
  }

  static Map<String, Object?>? _decodeObject(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      return decoded.cast<String, Object?>();
    } on FormatException {
      return null;
    }
  }
}
