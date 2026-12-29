import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  /// Value passed with `--dart-define=API_BASE_URL=...`. Always wins so the
  /// documented run command works even when a bundled `.env` also exists.
  static const _definedApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String? get _dotenvApiBaseUrl {
    if (!dotenv.isInitialized) return null;
    final value = dotenv.env['API_BASE_URL']?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Origin of the Laravel server, without `/api` (e.g. `http://10.0.2.2:8000`).
  static String get apiBaseUrl {
    final defined = _definedApiBaseUrl.trim();
    if (defined.isNotEmpty) return defined;
    return _dotenvApiBaseUrl ?? '';
  }

  static Uri? tryParseApiBase() {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    return uri;
  }

  static const loginPath = String.fromEnvironment(
    'API_LOGIN_PATH',
    defaultValue: '/api/login',
  );

  static bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;

  /// Builds the absolute URL for a relative media path returned by the API
  /// (e.g. `/avatars/avatar_1_123.jpg`). Absolute URLs are returned unchanged.
  static String? resolveUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final trimmed = value.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) return trimmed;
    final base = tryParseApiBase();
    if (base == null) return null;
    var basePath = base.path;
    if (basePath.endsWith('/')) {
      basePath = basePath.substring(0, basePath.length - 1);
    }
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return base.replace(path: '$basePath$path').toString();
  }
}
