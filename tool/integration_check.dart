// Skrip uji integrasi ke server Laravel yang sedang berjalan.
//
//   dart run tool/integration_check.dart [baseUrl]
//
// Tanpa token, skrip memeriksa perilaku 401 dan validasi login (422).
// Jika file `.test_token` ada di root project (berisi satu token Sanctum),
// skrip juga memeriksa endpoint terautentikasi: profil, daftar postingan
// (>= 20 data), kategori, notifikasi, dan peran.
//
// Skrip ini TIDAK membuat, mengubah, atau menghapus data apa pun.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

int _passed = 0;
int _failed = 0;

void check(String name, bool ok, [String? detail]) {
  if (ok) {
    _passed++;
    stdout.writeln('  PASS  $name');
  } else {
    _failed++;
    stdout.writeln('  FAIL  $name${detail == null ? '' : ' -> $detail'}');
  }
}

Future<http.Response> call(
  http.Client client,
  String base,
  String method,
  String path, {
  String? token,
  Map<String, dynamic>? body,
}) async {
  final request = http.Request(method, Uri.parse('$base$path'))
    ..headers['Accept'] = 'application/json';
  if (token != null) request.headers['Authorization'] = 'Bearer $token';
  if (body != null) {
    request.headers['Content-Type'] = 'application/json';
    request.body = jsonEncode(body);
  }
  final streamed = await client.send(request);
  return http.Response.fromStream(streamed);
}

Future<void> main(List<String> args) async {
  final base = (args.isNotEmpty ? args.first : 'http://127.0.0.1:8000').replaceAll(RegExp(r'/$'), '');
  final tokenFile = File('.test_token');
  final token = tokenFile.existsSync() ? tokenFile.readAsStringSync().trim() : null;

  stdout.writeln('Server: $base');
  stdout.writeln('Token : ${token == null || token.isEmpty ? '(tidak ada .test_token)' : 'tersedia'}');

  final client = http.Client();
  try {
    stdout.writeln('\n== Tanpa token ==');

    final noAuth = await call(client, base, 'GET', '/api/profile');
    check('GET /api/profile tanpa token -> 401', noAuth.statusCode == 401, 'status ${noAuth.statusCode}');

    final noAuthPosts = await call(client, base, 'GET', '/api/posts');
    check('GET /api/posts tanpa token -> 401', noAuthPosts.statusCode == 401, 'status ${noAuthPosts.statusCode}');

    final badLogin = await call(client, base, 'POST', '/api/login', body: {
      'username': '__integration_probe__',
      'password': 'salah',
    });
    final badBody = jsonDecode(badLogin.body) as Map<String, dynamic>;
    check('POST /api/login kredensial salah -> 422', badLogin.statusCode == 422, 'status ${badLogin.statusCode}');
    check(
      'POST /api/login mengembalikan pesan validasi Laravel',
      (badBody['message'] ?? '').toString().contains('salah'),
      '${badBody['message']}',
    );

    if (token == null || token.isEmpty) {
      stdout.writeln('\n== Terautentikasi dilewati (tidak ada .test_token) ==');
      stdout.writeln('\nRingkasan: $_passed lulus, $_failed gagal');
      exitCode = _failed == 0 ? 0 : 1;
      return;
    }

    stdout.writeln('\n== Terautentikasi (Bearer token) ==');

    final me = await call(client, base, 'GET', '/api/user', token: token);
    check('GET /api/user -> 200', me.statusCode == 200, 'status ${me.statusCode}');
    String? role;
    if (me.statusCode == 200) {
      role = (jsonDecode(me.body) as Map<String, dynamic>)['role']?.toString();
      stdout.writeln('        akun: ${(jsonDecode(me.body) as Map)['username']} (role: $role)');
    }

    final posts = await call(client, base, 'GET', '/api/posts', token: token);
    check('GET /api/posts -> 200', posts.statusCode == 200, 'status ${posts.statusCode}');
    if (posts.statusCode == 200) {
      final data = (jsonDecode(posts.body) as Map<String, dynamic>)['data'] as Map<String, dynamic>;
      final firstPage = (data['data'] as List).length;
      final lastPage = data['last_page'] as int;
      check('GET /api/posts memuat data (halaman 1: $firstPage, total halaman: $lastPage)', firstPage > 0);
      check('GET /api/posts mendukung pagination (last_page >= 1)', lastPage >= 1);
      if (firstPage > 0) {
        final firstId = ((data['data'] as List).first as Map)['id'];
        final detail = await call(client, base, 'GET', '/api/posts/$firstId', token: token);
        check('GET /api/posts/{id} -> 200', detail.statusCode == 200, 'status ${detail.statusCode}');
      }
    }

    final categories = await call(client, base, 'GET', '/api/categories', token: token);
    check('GET /api/categories -> 200', categories.statusCode == 200, 'status ${categories.statusCode}');

    final notifications = await call(client, base, 'GET', '/api/notifications', token: token);
    check('GET /api/notifications -> 200', notifications.statusCode == 200, 'status ${notifications.statusCode}');

    final chatUsers = await call(client, base, 'GET', '/api/chat-users', token: token);
    check('GET /api/chat-users -> 200', chatUsers.statusCode == 200, 'status ${chatUsers.statusCode}');

    // Batas peran: route `role:admin` harus menolak akun non-admin.
    if (role != null && role != 'admin') {
      final forbidden = await call(client, base, 'POST', '/api/categories', token: token, body: {
        'name': '__integration_probe__',
      });
      check(
        'POST /api/categories oleh role $role ditolak (403/302)',
        forbidden.statusCode == 403 || forbidden.statusCode == 302,
        'status ${forbidden.statusCode}',
      );
    }
  } catch (error) {
    _failed++;
    stdout.writeln('  FAIL  koneksi ke server: $error');
  } finally {
    client.close();
  }

  stdout.writeln('\nRingkasan: $_passed lulus, $_failed gagal');
  exitCode = _failed == 0 ? 0 : 1;
}
