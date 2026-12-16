import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _rawBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static String get baseUrl {
    final trimmed = _rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(trimmed);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      throw StateError(
        'API_BASE_URL must be a valid http(s) URL provided via '
        '--dart-define-from-file=.env or --dart-define=API_BASE_URL=...',
      );
    }
    if (kReleaseMode && uri.scheme != 'https') {
      throw StateError('API_BASE_URL must use https:// in release builds.');
    }
    return trimmed;
  }

  static const String turnstileSiteKey = String.fromEnvironment(
    'TURNSTILE_SITE_KEY',
    defaultValue: '',
  );

  static const String turnstileBaseUrl = String.fromEnvironment(
    'TURNSTILE_BASE_URL',
    defaultValue: 'http://localhost',
  );

  static Uri authUri(String path) => Uri.parse('$baseUrl/auth$path');

  static Uri restUri(String path, [Map<String, String>? queryParameters]) {
    final base = Uri.parse('$baseUrl/rest$path');
    if (queryParameters == null || queryParameters.isEmpty) return base;
    return base.replace(queryParameters: queryParameters);
  }
}
