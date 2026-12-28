import '../config/app_config.dart';
import 'api_client.dart';

class AuthService {
  const AuthService(this._client);

  final ApiClient _client;

  Future<void> login({required String username, required String password}) async {
    final response = await _client.post(
      AppConfig.loginPath,
      authorized: false,
      body: {'username': username, 'password': password},
    );
    final token = _findToken(response);
    if (token == null || token.isEmpty) {
      throw const ApiException(
        'Respons login tidak berisi token Bearer. Source Laravel yang tersedia hanya menyediakan login web berbasis session; endpoint login API perlu disediakan oleh server.',
      );
    }
    await _client.saveToken(token);
  }

  Future<bool> hasSession() async {
    final token = await _client.readToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> logout() => _client.clearToken();

  String? _findToken(Object? response) {
    if (response is! Map) return null;
    final root = Map<String, dynamic>.from(response);
    for (final key in ['token', 'access_token', 'plainTextToken']) {
      final value = root[key]?.toString();
      if (value != null && value.isNotEmpty) return value;
    }
    final data = root['data'];
    if (data is Map) return _findToken(data);
    return null;
  }
}