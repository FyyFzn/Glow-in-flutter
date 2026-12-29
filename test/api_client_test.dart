import 'dart:convert';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// These tests check how the client reacts to the responses Laravel gives.
/// They use a mocked HTTP client; they do not talk to the Laravel server.
void main() {
  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
  });

  /// Builds a client whose requests are answered by [handler]. When [token]
  /// is given it is stored first, as a previous login would have done.
  /// `lastRequest` returns the most recent request the client sent.
  Future<({ApiClient client, http.Request? Function() lastRequest})> clientWith(
    Future<http.Response> Function(http.Request request) handler, {
    String? token,
    void Function()? onUnauthorized,
  }) async {
    http.Request? seen;
    final client = ApiClient(httpClient: MockClient((request) async {
      seen = request;
      return handler(request);
    }))
      ..onUnauthorized = onUnauthorized;
    if (token != null) await client.saveToken(token);
    return (client: client, lastRequest: () => seen);
  }

  Future<Object?> failingCall(Future<Object?> Function() call) async {
    try {
      await call();
      fail('Expected an ApiException.');
    } on ApiException catch (e) {
      return e;
    }
  }

  test('sends the Bearer token and JSON Accept header without following redirects', () async {
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('{"success":true,"data":[]}', 200),
      token: 'abc123',
    );

    final result = await client.get('/api/posts');

    expect(result, {'success': true, 'data': []});
    final request = lastRequest()!;
    expect(request.url.toString(), 'http://10.0.2.2:8000/api/posts');
    expect(request.headers['Authorization'], 'Bearer abc123');
    expect(request.headers['Accept'], 'application/json');
    expect(request.followRedirects, isFalse);
  });

  test('PUT sends a JSON body', () async {
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('{"success":true}', 200),
      token: 'abc123',
    );

    await client.put('/api/posts/1', body: {'content': 'x'});

    final request = lastRequest()!;
    expect(request.method, 'PUT');
    expect(request.headers['Content-Type'], 'application/json');
    expect(jsonDecode(request.body), {'content': 'x'});
  });

  test('401 with a token clears the token and ends the session when profile also rejects it', () async {
    var unauthorized = false;
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('{"message":"Unauthenticated."}', 401),
      token: 'expired',
      onUnauthorized: () => unauthorized = true,
    );

    final error = await failingCall(() => client.get('/api/posts'));

    expect(error, isA<ApiException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue));
    expect(await client.readToken(), isNull);
    expect(unauthorized, isTrue);
  });

  test('401 from an endpoint shadowed by a web route keeps the token when profile still accepts it', () async {
    var unauthorized = false;
    final (:client, :lastRequest) = await clientWith(
      (request) async {
        if (request.url.path == '/api/notifications/realtime') {
          return http.Response('{"message":"Unauthenticated."}', 401);
        }
        return http.Response('{"id":1,"username":"postinger"}', 200);
      },
      token: 'valid',
      onUnauthorized: () => unauthorized = true,
    );

    final error = await failingCall(() => client.get('/api/notifications/realtime'));

    expect(error, isA<ApiException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue));
    expect(await client.readToken(), 'valid');
    expect(unauthorized, isFalse);
  });

  test('401 without a token reports the message and does not end a session', () async {
    var unauthorized = false;
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('{"message":"Username atau Password salah!"}', 401),
      onUnauthorized: () => unauthorized = true,
    );

    final error = await failingCall(
      () => client.post('/api/login', authorized: false, body: {'username': 'a', 'password': 'b'}),
    );

    expect(error, isA<ApiException>().having((e) => e.message, 'message', 'Username atau Password salah!'));
    expect(unauthorized, isFalse);
  });

  test('403 keeps the token', () async {
    var unauthorized = false;
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response(
        '{"success":false,"message":"Tidak diizinkan mengubah postingan ini."}',
        403,
      ),
      token: 'valid',
      onUnauthorized: () => unauthorized = true,
    );

    final error = await failingCall(() => client.put('/api/posts/1', body: {'content': 'x'}));

    expect(error, isA<ApiException>().having((e) => e.isForbidden, 'isForbidden', isTrue));
    expect(error, isA<ApiException>().having((e) => e.message, 'message', contains('Tidak diizinkan')));
    expect(await client.readToken(), 'valid');
    expect(unauthorized, isFalse);
  });

  test('a redirect from the role middleware is reported as forbidden and keeps the token', () async {
    var unauthorized = false;
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('', 302, headers: {'location': 'http://10.0.2.2:8000/'}),
      token: 'valid',
      onUnauthorized: () => unauthorized = true,
    );

    final error = await failingCall(() => client.post('/api/posts/1/like', body: {'type': 'like'}));

    expect(error, isA<ApiException>().having((e) => e.isForbidden, 'isForbidden', isTrue));
    expect(await client.readToken(), 'valid');
    expect(unauthorized, isFalse);
  });

  test('a web page answered with 200 is an error, not a success', () async {
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response('<!DOCTYPE html><html><body>Login</body></html>', 200, headers: {
        'content-type': 'text/html',
      }),
    );

    final error = await failingCall(() => client.get('/api/posts'));

    expect(error, isA<ApiException>());
  });

  test('validation errors show the first message and the status code', () async {
    final (:client, :lastRequest) = await clientWith(
      (_) async => http.Response(
        jsonEncode({
          'message': 'The given data was invalid.',
          'errors': {
            'username': ['The username has already been taken.'],
          },
        }),
        422,
      ),
      token: 'valid',
    );

    final error = await failingCall(() => client.put('/api/profile', body: {'username': 'x'}));

    expect(error, isA<ApiException>().having((e) => e.message, 'message', 'The username has already been taken.'));
    expect(error, isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422));
  });
}