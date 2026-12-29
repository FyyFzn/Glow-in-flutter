import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/models/user_profile.dart';
import 'package:glowin_flutter/screens/follows_screen.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:glowin_flutter/services/glowin_api.dart';
import 'package:glowin_flutter/widgets/app_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Widget tests for the Followers/Following CRUD screen (`/api/followers`).
void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  const jsonHeaders = {'content-type': 'application/json'};

  Map<String, dynamic> follower() => {
        'id': 3,
        'name': 'Citra',
        'username': 'citra',
        'follow_id': 5,
        'follower_id': 3,
        'following_id': 1,
      };

  ({GlowinApi api, List<http.Request> requests}) makeApi() {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final path = request.url.path;
      if (request.method == 'GET' && path == '/api/followers') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'followers': [follower()],
              'counts': {'followers': 1},
            },
          }),
          200,
          headers: jsonHeaders,
        );
      }
      if (request.method == 'GET' && path == '/api/following') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'following': [],
              'counts': {'following': 0},
            },
          }),
          200,
          headers: jsonHeaders,
        );
      }
      if (request.method == 'GET' && path == '/api/followers/5') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'follow_id': 5,
              'follower_id': 3,
              'following_id': 1,
              'followed_at': '2026-12-20T10:00:00.000000Z',
              'follower': {'id': 3, 'name': 'Citra', 'username': 'citra'},
              'following': {'id': 1, 'name': 'Saya', 'username': 'saya'},
            },
          }),
          200,
          headers: jsonHeaders,
        );
      }
      if (request.method == 'POST' && path == '/api/followers') {
        return http.Response(jsonEncode({'success': true}), 201, headers: jsonHeaders);
      }
      if (request.method == 'PUT' && path == '/api/followers/5') {
        return http.Response(jsonEncode({'success': true}), 200, headers: jsonHeaders);
      }
      if (request.method == 'DELETE' && path == '/api/followers/5') {
        return http.Response(jsonEncode({'success': true}), 200, headers: jsonHeaders);
      }
      return http.Response(jsonEncode({'message': 'Not found'}), 404, headers: jsonHeaders);
    });
    return (api: GlowinApi(ApiClient(httpClient: client)), requests: requests);
  }

  Widget wrap(GlowinApi api) => AppSession(
        api: api,
        user: const GlowinUser(id: 1, username: 'saya', name: 'Saya', role: 'postinger'),
        child: MaterialApp(home: FollowsScreen(api: api)),
      );

  testWidgets('shows the follower list and adds a follower relation', (tester) async {
    final (:api, :requests) = makeApi();
    await tester.pumpWidget(wrap(api));
    await tester.pumpAndSettle();

    expect(find.text('Citra'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Tambah Pengikut'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Tambah Pengikut'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '9');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    final post = requests.lastWhere((r) => r.method == 'POST' && r.url.path == '/api/followers');
    expect(jsonDecode(post.body), {'follower_id': 9});
  });

  testWidgets('shows relation detail from GET /api/followers/{id} and updates it', (tester) async {
    final (:api, :requests) = makeApi();
    await tester.pumpWidget(wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detail'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Relasi'), findsOneWidget);
    expect(find.text('Citra (@citra)'), findsOneWidget);
    expect(find.text('Saya (@saya)'), findsOneWidget);
    expect(requests.where((r) => r.method == 'GET' && r.url.path == '/api/followers/5'), isNotEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Tutup'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ubah'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '7');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    final put = requests.lastWhere((r) => r.method == 'PUT' && r.url.path == '/api/followers/5');
    expect(jsonDecode(put.body), {'follower_id': 7});
  });

  testWidgets('deletes a follower relation with confirmation', (tester) async {
    final (:api, :requests) = makeApi();
    await tester.pumpWidget(wrap(api));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pengikut?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(requests.where((r) => r.method == 'DELETE' && r.url.path == '/api/followers/5'), isNotEmpty);
  });
}
