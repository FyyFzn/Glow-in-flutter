import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:glowin_flutter/services/auth_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Login memakai `POST /api/login` milik Laravel
/// (`Api\AuthController@login`), yang membalas token di `data.token`.
void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  ApiClient clientReturning(http.Response Function(http.Request request) handler) {
    return ApiClient(httpClient: MockClient((request) async => handler(request)));
  }

  test('login posts username and password and stores the Sanctum token', () async {
    late http.Request seen;
    final client = clientReturning((request) {
      seen = request;
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Login berhasil.',
          'data': {
            'user': {'id': 1, 'username': 'postinger', 'role': 'postinger'},
            'token': '5|secret-token',
            'token_type': 'Bearer',
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthService(client);

    await auth.login(username: 'postinger', password: 'rahasia');

    expect(seen.method, 'POST');
    expect(seen.url.toString(), 'http://10.0.2.2:8000/api/login');
    expect(seen.headers['Authorization'], isNull, reason: 'login belum punya token');
    expect(jsonDecode(seen.body), {'username': 'postinger', 'password': 'rahasia'});
    expect(await client.readToken(), '5|secret-token');
    expect(await auth.hasSession(), isTrue);
  });

  test('login failure surfaces the Laravel validation message', () async {
    final client = clientReturning((_) => http.Response(
          jsonEncode({
            'message': 'Username atau password salah.',
            'errors': {
              'username': ['Username atau password salah.'],
            },
          }),
          422,
          headers: {'content-type': 'application/json'},
        ));
    final auth = AuthService(client);

    await expectLater(
      auth.login(username: 'postinger', password: 'salah'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', 'Username atau password salah.')),
    );
    expect(await client.readToken(), isNull);
  });

  test('login without a token in the response is reported, not stored', () async {
    final client = clientReturning((_) => http.Response(jsonEncode({'success': true}), 200));
    final auth = AuthService(client);

    await expectLater(
      auth.login(username: 'postinger', password: 'rahasia'),
      throwsA(isA<ApiException>()),
    );
    expect(await client.readToken(), isNull);
  });

  test('logout clears the stored token', () async {
    final client = clientReturning((_) => http.Response('{}', 200));
    final auth = AuthService(client);

    await client.saveToken('1|abc');
    expect(await auth.hasSession(), isTrue);

    await auth.logout();
    expect(await auth.hasSession(), isFalse);
    expect(await client.readToken(), isNull);
  });
}
