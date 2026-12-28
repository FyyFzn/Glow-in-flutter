class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const loginPath = String.fromEnvironment(
    'API_LOGIN_PATH',
    defaultValue: '/api/login',
  );

  static bool get isApiConfigured => apiBaseUrl.trim().isNotEmpty;
}