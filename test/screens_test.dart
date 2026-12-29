import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/models/user_profile.dart';
import 'package:glowin_flutter/screens/explore_screen.dart';
import 'package:glowin_flutter/screens/feed_screen.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:glowin_flutter/services/glowin_api.dart';
import 'package:glowin_flutter/widgets/app_session.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Widget tests for the two data screens required by the TUBES rubric:
/// the feed (`ListView.builder`) and Explore (`GridView.builder`).
void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  Map<String, dynamic> post(int id, String content, {String username = 'dinda'}) => {
        'id': id,
        'user_id': id + 100,
        'content': content,
        'category_id': 1,
        'category': {'id': 1, 'name': 'Curhat'},
        'image': 'https://example.com/post.jpg',
        'is_anonymous': false,
        'likes_count': 2,
        'comments_count': 1,
        'created_at': '2026-12-20T10:00:00.000000Z',
        'user': {'id': id + 100, 'name': 'Dinda', 'username': username, 'profile_pic': null},
      };

  Map<String, dynamic> page(List<Map<String, dynamic>> posts, {int current = 1, int last = 1}) => {
        'success': true,
        'data': {
          'current_page': current,
          'last_page': last,
          'data': posts,
        },
      };

  GlowinApi apiWith(http.Response Function(http.Request request) handler) {
    return GlowinApi(ApiClient(httpClient: MockClient((request) async => handler(request))));
  }

  Widget wrap(GlowinApi api, Widget child) {
    return AppSession(
      api: api,
      user: const GlowinUser(id: 1, username: 'postinger', name: 'Postinger', role: 'postinger'),
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  testWidgets('feed renders posts from GET /api/posts in a ListView', (tester) async {
    final api = apiWith((request) {
      if (request.url.path == '/api/posts') {
        return http.Response(
          jsonEncode(page([
            post(1, 'Postingan pertama'),
            post(2, 'Postingan kedua'),
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {'following': []}}), 200);
    });

    await tester.pumpWidget(wrap(api, FeedScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('Postingan pertama'), findsOneWidget);
    expect(find.text('Postingan kedua'), findsOneWidget);
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Following'), findsOneWidget);
  });

  testWidgets('feed hides dummy_* accounts like HomeController does', (tester) async {
    final api = apiWith((request) {
      if (request.url.path == '/api/posts') {
        return http.Response(
          jsonEncode(page([
            post(1, 'Postingan asli'),
            post(2, 'Postingan dummy', username: 'dummy_citra_lestari'),
          ])),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(jsonEncode({'success': true, 'data': {'following': []}}), 200);
    });

    await tester.pumpWidget(wrap(api, FeedScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Postingan asli'), findsOneWidget);
    expect(find.text('Postingan dummy'), findsNothing);
  });

  testWidgets('feed shows an error state with a retry button when the API fails', (tester) async {
    final api = apiWith((request) => http.Response(
          jsonEncode({'message': 'Server Error'}),
          500,
          headers: {'content-type': 'application/json'},
        ));

    await tester.pumpWidget(wrap(api, FeedScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.text('Server Error'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('explore loads at least 20 posts into a GridView', (tester) async {
    final api = apiWith((request) {
      final pageNumber = int.parse(request.url.queryParameters['page'] ?? '1');
      final posts = pageNumber == 1
          ? List.generate(15, (i) => post(i + 1, 'Explore ${i + 1}'))
          : List.generate(10, (i) => post(i + 16, 'Explore ${i + 16}'));
      return http.Response(
        jsonEncode(page(posts, current: pageNumber, last: 2)),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    await tester.pumpWidget(wrap(api, ExploreScreen(api: api)));
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('25 postingan dari API'), findsOneWidget);
  });
}
