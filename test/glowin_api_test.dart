import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/services/api_client.dart';
import 'package:glowin_flutter/services/glowin_api.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Checks the requests the API service builds and how it reads Laravel's
/// responses. The HTTP layer is mocked; no Laravel server is involved.
void main() {
  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
    FlutterSecureStorage.setMockInitialValues({});
  });

  /// Returns the API service and a function giving the last sent request.
  ({GlowinApi api, http.Request? Function() lastRequest}) apiWith(
    Future<http.Response> Function(http.Request request) handler,
  ) {
    http.Request? seen;
    final client = ApiClient(httpClient: MockClient((request) async {
      seen = request;
      return handler(request);
    }));
    return (api: GlowinApi(client), lastRequest: () => seen);
  }

  group('comments', () {
    test('GET lists comments of one post using the post_id query parameter', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'data': [
              {'id': 7, 'post_id': 5, 'user_id': 2, 'comment_text': 'Semangat!', 'user': {'id': 2, 'name': 'Budi'}},
            ],
          }),
          200,
        ),
      );

      final comments = await api.getComments(5);

      final request = lastRequest()!;
      expect(request.url.path, '/api/posts/5/comments');
      expect(request.url.queryParameters, {'post_id': '5'});
      expect(comments.single['comment_text'], 'Semangat!');
      expect(comments.single['user_id'], 2);
    });

    test('POST sends post_id and comment_text to the post route', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'id': 8, 'comment_text': 'Halo'}), 201),
      );

      await api.createComment(postId: 5, text: 'Halo');

      final request = lastRequest()!;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/posts/5/comments');
      expect(jsonDecode(request.body), {'post_id': 5, 'comment_text': 'Halo'});
    });

    test('DELETE removes a comment by id', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'message': 'Comment deleted successfully.'}), 200),
      );

      await api.deleteComment(8);

      expect(lastRequest()!.url.path, '/api/mobile/comments/8');
      expect(lastRequest()!.method, 'DELETE');
    });
  });

  group('follow', () {
    test('GET /api/profile/followers reads data.followers', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'message': 'Followers retrieved successfully',
            'data': {
              'followers': [
                {'id': 3, 'name': 'Citra', 'username': 'citra', 'role': 'postinger'},
              ],
              'counts': {'followers': 1},
            },
          }),
          200,
        ),
      );

      final data = await api.getFollowers();

      expect(lastRequest()!.url.path, '/api/profile/followers');
      expect((data['followers'] as List).single['username'], 'citra');
    });

    test('unfollow uses DELETE /api/users/{id}/follow', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.unfollowUser(3);

      final request = lastRequest()!;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/users/3/follow');
    });

    test('removeFollower uses DELETE /api/users/{id}/follower', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.removeFollower(3);

      final request = lastRequest()!;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/users/3/follower');
    });
  });

  group('follow CRUD', () {
    test('GET /api/followers reads data.followers', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'followers': [
                {'id': 3, 'name': 'Citra', 'username': 'citra', 'follow_id': 5},
              ],
              'counts': {'followers': 1},
            },
          }),
          200,
        ),
      );

      final data = await api.getFollowerRelations();

      expect(lastRequest()!.url.path, '/api/followers');
      expect((data['followers'] as List).single['follow_id'], 5);
    });

    test('GET /api/followers/{id} reads the relation detail', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'follow_id': 5,
              'follower_id': 3,
              'following_id': 1,
              'follower': {'name': 'Citra', 'username': 'citra'},
            },
          }),
          200,
        ),
      );

      final detail = await api.getFollowerRelation(5);

      expect(lastRequest()!.url.path, '/api/followers/5');
      expect(detail['follower_id'], 3);
    });

    test('POST /api/followers sends follower_id', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 201),
      );

      await api.createFollowerRelation(followerId: 9);

      final request = lastRequest()!;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/followers');
      expect(jsonDecode(request.body), {'follower_id': 9});
    });

    test('PUT /api/followers/{id} sends follower_id', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.updateFollowerRelation(id: 5, followerId: 7);

      final request = lastRequest()!;
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/followers/5');
      expect(jsonDecode(request.body), {'follower_id': 7});
    });

    test('DELETE /api/followers/{id} removes the relation', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.deleteFollowerRelation(5);

      final request = lastRequest()!;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/followers/5');
    });

    test('GET /api/following reads data.following', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'following': [
                {'id': 8, 'name': 'Bima', 'username': 'bima', 'follow_id': 6},
              ],
              'counts': {'following': 1},
            },
          }),
          200,
        ),
      );

      final data = await api.getFollowingRelations();

      expect(lastRequest()!.url.path, '/api/following');
      expect((data['following'] as List).single['follow_id'], 6);
    });

    test('GET /api/following/{id} reads the relation detail', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {'follow_id': 6, 'follower_id': 1, 'following_id': 8},
          }),
          200,
        ),
      );

      final detail = await api.getFollowingRelation(6);

      expect(lastRequest()!.url.path, '/api/following/6');
      expect(detail['following_id'], 8);
    });

    test('POST /api/following sends following_id', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 201),
      );

      await api.createFollowingRelation(followingId: 8);

      final request = lastRequest()!;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/following');
      expect(jsonDecode(request.body), {'following_id': 8});
    });

    test('PUT /api/following/{id} sends following_id', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.updateFollowingRelation(id: 6, followingId: 10);

      final request = lastRequest()!;
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/following/6');
      expect(jsonDecode(request.body), {'following_id': 10});
    });

    test('DELETE /api/following/{id} removes the relation', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'success': true}), 200),
      );

      await api.deleteFollowingRelation(6);

      final request = lastRequest()!;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/following/6');
    });
  });

  group('messages', () {
    test('GET /api/messages/{id} reads one message', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 11,
              'sender_id': 1,
              'receiver_id': 2,
              'message': 'Halo',
              'created_at': '2026-12-20T10:00:00.000000Z',
            },
          }),
          200,
        ),
      );

      final message = await api.getMessage(11);

      expect(lastRequest()!.url.path, '/api/messages/11');
      expect(message.message, 'Halo');
    });
  });

  group('profile', () {
    test('GET /api/profile reads the account from the response root', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(
          jsonEncode({
            'id': 1,
            'username': 'nadia',
            'name': 'Nadia',
            'role': 'spesialis',
            'bio': 'Halo',
            'posts_count': 2,
            'followers_count': 3,
            'following_count': 4,
            'posts': [
              {'id': 9, 'user_id': 1, 'content': 'Cerita', 'is_anonymous': false, 'user': {'name': 'Nadia'}},
            ],
          }),
          200,
        ),
      );

      final user = await api.getProfile();

      expect(lastRequest()!.url.path, '/api/profile');
      expect(user.role, 'spesialis');
      expect(user.postsCount, 2);
      expect(user.posts.single.id, 9);
      expect(user.posts.single.userId, 1);
    });

    test('avatar upload is multipart with the avatar field and reads data', () async {
      final file = File('${Directory.systemTemp.path}/glowin_avatar_test.jpg');
      await file.writeAsBytes([0xFF, 0xD8, 0xFF]);
      addTearDown(() => file.delete());
      http.Request? seen;
      final client = ApiClient(httpClient: MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({'message': 'Avatar uploaded successfully', 'data': {'id': 1, 'username': 'nadia'}}),
          200,
        );
      }));

      final user = await GlowinApi(client).uploadAvatar(file.path);

      // MockClient flattens the multipart request; check what it carried.
      final request = seen!;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/profile/avatar');
      expect(request.headers['content-type'], startsWith('multipart/form-data'));
      expect(latin1.decode(request.bodyBytes), contains('name="avatar"'));
      expect(user.id, 1);
    });

    test('DELETE /api/profile sends the password', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'message': 'Account deleted successfully.'}), 200),
      );

      await api.deleteAccount(password: 'secret');

      final request = lastRequest()!;
      expect(request.method, 'DELETE');
      expect(request.url.path, '/api/profile');
      expect(jsonDecode(request.body), {'password': 'secret'});
    });
  });

  group('schedule and booking', () {
    test('createSchedule posts the Laravel field names', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'data': {'id': 12}}), 201),
      );

      final response = await api.createSchedule(
        availableDate: '2026-01-05',
        startTime: '09:00',
        endTime: '10:00',
        priceAmount: 50000,
      );

      final request = lastRequest()!;
      expect(request.url.path, '/api/schedules');
      expect(jsonDecode(request.body), {
        'available_date': '2026-01-05',
        'start_time': '09:00',
        'end_time': '10:00',
        'price_amount': 50000,
      });
      expect(response['data']['id'], 12);
    });

    test('updateSchedule only sends the fields that are set', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'data': {'id': 12}}), 200),
      );

      await api.updateSchedule(id: 12, startTime: '10:00', endTime: '11:00');

      expect(jsonDecode(lastRequest()!.body), {'start_time': '10:00', 'end_time': '11:00'});
    });

    test('updateBooking sends the status to PUT /api/bookings/{id}', () async {
      final (:api, :lastRequest) = apiWith(
        (_) async => http.Response(jsonEncode({'data': {'id': 4}}), 200),
      );

      await api.updateBooking(id: 4, status: 'confirmed');

      final request = lastRequest()!;
      expect(request.method, 'PUT');
      expect(request.url.path, '/api/bookings/4');
      expect(jsonDecode(request.body), {'status': 'confirmed'});
    });
  });
}