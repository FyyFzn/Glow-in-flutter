import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient}) : _httpClient = httpClient ?? http.Client();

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

  Future<Object?> delete(String path) => _request('DELETE', path);

  Future<void> saveToken(String token) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('glowin_api_token', token);
  }

  Future<String?> readToken() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString('glowin_api_token');
  }

  Future<void> clearToken() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('glowin_api_token');
  }

  Future<Object?> _request(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, dynamic>? body,
    bool authorized = true,
  }) async {
    if (!AppConfig.isApiConfigured) {
      throw const ApiException(
        'API belum dikonfigurasi. Jalankan dengan --dart-define=API_BASE_URL=https://host-publik.',
      );
    }

    final baseUri = Uri.tryParse(AppConfig.apiBaseUrl.trim());
    if (baseUri == null || !baseUri.hasScheme || baseUri.host.isEmpty) {
      throw const ApiException('Format API_BASE_URL tidak valid.');
    }

    final basePath = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    final endpointPath = path.startsWith('/') ? path : '/$path';
    final uri = baseUri.replace(
      path: '$basePath$endpointPath',
      queryParameters: query.isEmpty ? null : query,
    );

    final token = authorized ? await readToken() : null;
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    try {
      final streamed = await _httpClient.send(request);
      final response = await http.Response.fromStream(streamed);
      final decoded = _decodeResponse(response.body);

      if (response.statusCode == 401) {
        if (token != null) {
          await clearToken();
          onUnauthorized?.call();
        }
        throw ApiException(_messageFrom(decoded, 'Sesi berakhir. Silakan masuk kembali.'), statusCode: 401);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          _messageFrom(decoded, 'Permintaan gagal (${response.statusCode}).'),
          statusCode: response.statusCode,
        );
      }
      return decoded;
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException('Tidak dapat terhubung ke API: $error');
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
      final message = response['message'];
      if (message != null && message.toString().trim().isNotEmpty) {
        return message.toString();
      }
      final errors = response['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
    }
    return fallback;
  }
}