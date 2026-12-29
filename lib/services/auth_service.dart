import '../config/app_config.dart';
import 'api_client.dart';

/// Session handling for the Flutter app.
///
/// Laravel menyediakan `POST /api/login` (`Api\AuthController@login`) yang
/// menukar `username` + `password` dengan token Sanctum. Bentuk respons:
///
/// ```json
/// { "success": true, "message": "Login berhasil.",
///   "data": { "user": {...}, "token": "1|xxxx", "token_type": "Bearer" } }
/// ```
///
/// Route API lain memakai middleware `auth:sanctum` (Bearer token). Laravel
/// tidak punya route API untuk mencabut token, jadi [logout] hanya menghapus
/// token dari perangkat ini.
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
        'Respons login tidak berisi token Bearer. Pastikan server Laravel menjalankan POST /api/login.',
      );
    }
    await _client.saveToken(token);
  }

  Future<bool> hasSession() async {
    final token = await _client.readToken();
    return token != null && token.isNotEmpty;
  }

  /// Ends the local session. There is no Laravel API route to revoke a token.
  Future<void> logout() => _client.clearToken();

  /// Token ada di `data.token`; kunci lain diterima agar tahan terhadap
  /// perubahan kecil pada respons.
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
