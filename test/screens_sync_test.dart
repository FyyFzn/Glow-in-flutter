import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/models/user_profile.dart';
import 'package:glowin_flutter/screens/chat_screen.dart';
import 'package:glowin_flutter/screens/user_profile_screen.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:glowin_flutter/services/glowin_api.dart';
import 'package:glowin_flutter/widgets/app_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Widget tests for the Laravel-parity work: chat search (`chat/index.blade.php`)
/// and the public profile actions (`profile/show.blade.php`).
void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  GlowinApi apiWith(http.Response Function(http.Request request) handler) {
    return GlowinApi(ApiClient(httpClient: MockClient((request) async => handler(request))));
  }

  const me = GlowinUser(id: 1, username: 'postinger', name: 'Postinger', role: 'postinger');

  Widget wrap(GlowinApi api, Widget child) {
    return AppSession(
      api: api,
      user: me,
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('chat search filters contacts by name or username', (tester) async {
    final api = apiWith((request) {
      if (request.url.path == '/api/mobile/chat/contacts') {
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': [
              {'id': 2, 'name': 'Bima Pratama', 'username': 'bima'},
              {'id': 3, 'name': 'Citra Maharani', 'username': 'citra'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {'following': []}}), 200);
    });

    await tester.pumpWidget(wrap(api, ChatScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Search chats...'), findsOneWidget);
    expect(find.text('Bima Pratama'), findsOneWidget);
    expect(find.text('Citra Maharani'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'citra');
    await tester.pumpAndSettle();

    expect(find.text('Bima Pratama'), findsNothing);
    expect(find.text('Citra Maharani'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tidak-ada');
    await tester.pumpAndSettle();

    expect(find.text('Belum ada kontak'), findsOneWidget);
  });

  testWidgets('own profile shows Edit Profile and the Laravel empty state', (tester) async {
    final api = apiWith((request) {
      if (request.url.path == '/api/users/postinger') {
        return http.Response(
          jsonEncode({
            'id': 1,
            'username': 'postinger',
            'name': 'Postinger',
            'role': 'postinger',
            'bio': null,
            'location': null,
            'profile_pic': null,
            'header_pic': null,
            'followers_count': 2,
            'following_count': 3,
            'posts_count': 0,
            'created_at': '2026-01-05T00:00:00.000000Z',
            'posts': [],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    await tester.pumpWidget(
      AppSession(
        api: api,
        user: me,
        child: MaterialApp(home: UserProfileScreen(api: api, username: 'postinger')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('No posts yet.'), findsOneWidget);
    expect(find.text('No bio available.'), findsOneWidget);
    expect(find.text('Unknown location'), findsOneWidget);
  });

  testWidgets('another account profile shows the Follow pill', (tester) async {
    final api = apiWith((request) {
      if (request.url.path == '/api/users/bima') {
        return http.Response(
          jsonEncode({
            'id': 2,
            'username': 'bima',
            'name': 'Bima Pratama',
            'role': 'postinger',
            'followers_count': 1,
            'following_count': 1,
            'posts_count': 0,
            'posts': [],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path == '/api/users/2/follow/status') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'is_following': false},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
    });

    await tester.pumpWidget(
      AppSession(
        api: api,
        user: me,
        child: MaterialApp(home: UserProfileScreen(api: api, username: 'bima')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Edit Profile'), findsNothing);
  });
}
