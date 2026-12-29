import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  /// The token was rejected by the server; the session is no longer valid.
  bool get isUnauthorized => statusCode == 401;

  /// The session is valid, but the account is not allowed to perform the action.
  bool get isForbidden => statusCode == 403;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient}) : _httpClient = httpClient ?? http.Client();

  static const tokenKey = 'glowin_api_token';

  /// Token disimpan di Android Keystore / iOS Keychain lewat
  /// `flutter_secure_storage`, bukan di `SharedPreferences` yang tidak
  /// terenkripsi. API publik kelas ini tetap sama.
  static const _secureStorage = FlutterSecureStorage();

  final http.Client _httpClient;
  void Function()? onUnauthorized;

  Future<Object?> get(
    String path, {
    Map<String, String> query = const {},
  }) {
    return _request('GET', path, query: query);
  }

  Future<Object?> post(
    String path, {
    Map<String, dynamic> body = const {},
    bool authorized = true,
  }) {
    return _request('POST', path, body: body, authorized: authorized);
  }

  Future<Object?> put(String path, {Map<String, dynamic> body = const {}}) {
    return _request('PUT', path, body: body);
  }

  Future<Object?> patch(String path, {Map<String, dynamic> body = const {}}) {
    return _request('PATCH', path, body: body);
  }

  Future<Object?> delete(String path, {Map<String, dynamic> body = const {}}) {
    return _request('DELETE', path, body: body);
  }

  Future<Object?> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    required String fileField,
    required String filePath,
  }) async {
    final uri = _resolve(path);
    final token = await readToken();
    final request = http.MultipartRequest('POST', uri)
      ..followRedirects = false
      ..fields.addAll(fields);
    request.headers.addAll(_headers(token));
    request.files.add(await http.MultipartFile.fromPath(fileField, filePath));

    try {
      final streamed = await _httpClient.send(request);
      final response = await http.Response.fromStream(streamed);
      return await _handleResponse(response, token);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Tidak dapat terhubung ke API: $error');
    }
  }

  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: tokenKey, value: token);
  }

  Future<String?> readToken() async {
    return _secureStorage.read(key: tokenKey);
  }

  Future<void> clearToken() async {
    await _secureStorage.delete(key: tokenKey);
  }

  Uri _resolve(String path) {
    final baseUri = AppConfig.tryParseApiBase();
    if (baseUri == null) {
      throw ApiException(
        AppConfig.isApiConfigured
            ? 'Format API_BASE_URL tidak valid.'
            : 'API belum dikonfigurasi. Jalankan dengan --dart-define=API_BASE_URL=http://10.0.2.2:8000 '
                'atau isi API_BASE_URL di file .env.',
      );
    }
    final basePath = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    final endpointPath = path.startsWith('/') ? path : '/$path';
    return baseUri.replace(path: '$basePath$endpointPath');
  }

  Map<String, String> _headers(String? token) => {
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
    bool authorized = true,
  }) async {
    final uri = _resolve(path).replace(
      queryParameters: query.isEmpty ? null : query,
    );

    final token = authorized ? await readToken() : null;
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers.addAll(_headers(token));
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    try {
      final streamed = await _httpClient.send(request);
      final response = await http.Response.fromStream(streamed);
      return await _handleResponse(response, token);
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Tidak dapat terhubung ke API: $error');
    }
  }

  /// Turns an HTTP response into data or an [ApiException].
  ///
  /// - 401 with a token: the token is invalid, so it is cleared and the
  ///   session ends.
  /// - 403 and 3xx: the session is valid but the action is not allowed for
  ///   this account (Laravel's role middleware answers with a redirect).
  ///   The token is kept.
  Future<Object?> _handleResponse(http.Response response, String? token) async {
    final decoded = _decodeResponse(response.body);

    if (response.statusCode == 401) {
      if (token != null && token.isNotEmpty && await _isTokenRejected(token)) {
        await clearToken();
        onUnauthorized?.call();
      }
      throw ApiException(
        _messageFrom(decoded, 'Sesi berakhir. Silakan masuk kembali.'),
        statusCode: 401,
      );
    }
    if (response.statusCode >= 300 && response.statusCode < 400) {
      throw const ApiException(
        'Aksi ini tidak diizinkan untuk peran akun Anda.',
        statusCode: 403,
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _messageFrom(decoded, 'Permintaan gagal (${response.statusCode}).'),
        statusCode: response.statusCode,
      );
    }
    if (decoded is String) {
      // The server answered with a web page instead of API data. Treating
      // this as success would make the UI show a change that never happened.
      throw const ApiException('Respons server bukan data API yang valid.');
    }
    return decoded;
  }

  /// Checks whether the profile endpoint also rejects [token].
  ///
  /// Some Laravel endpoints are shadowed by web routes under session auth
  /// (e.g. `GET /api/notifications/realtime` in `routes/web.php`), so a 401
  /// there does not always mean the token is invalid. The token is cleared
  /// only when `GET /api/profile` rejects it too.
  Future<bool> _isTokenRejected(String token) async {
    try {
      final request = http.Request('GET', _resolve('/api/profile'))
        ..followRedirects = false
        ..headers.addAll(_headers(token));
      final response = await http.Response.fromStream(await _httpClient.send(request));
      return response.statusCode == 401;
    } catch (_) {
      // Network problem: keep the session so screens can retry.
      return false;
    }
  }

  Object? _decodeResponse(String body) {
    if (body.trim().isEmpty) return null;
    try {
      return jsonDecode(body);
    } on FormatException {
      return body;
    }
  }

  String _messageFrom(Object? response, String fallback) {
    if (response is Map) {
      // A validation error names the field, which is more useful to the user
      // than Laravel's generic "The given data was invalid." message.
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      final message = response['message'];
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
      final error = response['error'];
      if (error != null && error.toString().trim().isNotEmpty) {
        return error.toString();
      }
    }
    return fallback;
  }
}
