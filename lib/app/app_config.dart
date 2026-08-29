import 'package:flutter/foundation.dart';

abstract final class AppConfig {
  static const String appName = 'CarGo';

  /// Public Mapbox access tokens are injected at build/run time and never
  /// committed to source control.
  static const String mapboxAccessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
  );

  /// Public API endpoint injected at build time. Private credentials must not
  /// be passed through dart-defines because client binaries cannot hide them.
  static const String apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const bool demoMode = bool.fromEnvironment(
    'CARGO_DEMO_MODE',
    defaultValue: kDebugMode,
  );

  static bool get hasMapboxToken => mapboxAccessToken.trim().isNotEmpty;
  static bool get hasApiBaseUrl => apiBaseUrl.trim().isNotEmpty;
}
