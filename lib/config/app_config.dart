import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static const _definedApiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static String get apiBaseUrl =>
      dotenv.env['API_BASE_URL'] ?? _definedApiBaseUrl;
  static const loginPath = String.fromEnvironment(
    'API_LOGIN_PATH',
    defaultValue: '/api/login',
  );

  static bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;
}