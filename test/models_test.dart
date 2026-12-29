import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/models/category.dart';
import 'package:glowin_flutter/models/message.dart';
import 'package:glowin_flutter/models/post.dart';
import 'package:glowin_flutter/models/user_profile.dart';

void main() {
  group('PostPage', () {
    test('parses Laravel paginator and nested post relations', () {
      final records = List.generate(
        20,
        (index) => {
          'id': index + 1,
          'content': 'Cerita ${index + 1}',
          'category_id': 3,
          'image': null,
          'is_anonymous': false,
          'likes_count': 2,
          'comments_count': 1,
          'created_at': '2026-01-01T10:00:00.000000Z',
          'user': {'name': 'Nadia', 'username': 'nadia'},
          'category': {'name': 'Self care'},
        },
      );

      final page = PostPage.fromApi({
        'success': true,
        'data': {
          'current_page': 1,
          'last_page': 2,
          'data': records,
        },
      });

      expect(page.posts, hasLength(20));
      expect(page.currentPage, 1);
      expect(page.lastPage, 2);
      expect(page.posts.first.authorName, 'Nadia');
      expect(page.posts.first.categoryName, 'Self care');
      expect(page.posts.first.categoryId, 3);
      expect(page.posts.first.likesCount, 2);
    });

    test('handles anonymous author and missing optional fields', () {
      final post = PostItem.fromJson({
        'id': '8',
        'content': 'Hari ini aku memilih diriku.',
        'is_anonymous': true,
        'user': {'username': 'private'},
      });

      expect(post.id, 8);
      expect(post.authorName, 'Anonim');
      expect(post.username, 'anonim');
      expect(post.categoryId, isNull);
      expect(post.imageUrl, isNull);
    });
  });

  test('parses category and message fields', () {
    final category = GlowinCategory.fromJson({'id': '4', 'name': 'Wellness'});
    final message = GlowinMessage.fromJson({
      'id': 12,
      'sender_id': '6',
      'receiver_id': 7,
      'message': 'Semangat!',
    });

    expect(category.id, 4);
    expect(category.description, isNull);
    expect(message.senderId, 6);
    expect(message.receiverId, 7);
    expect(message.message, 'Semangat!');
  });

  test('PostItem reads the author id used for ownership checks', () {
    final post = PostItem.fromJson({'id': 3, 'user_id': 11, 'content': 'Halo', 'user': {'id': 11}});

    expect(post.userId, 11);
    expect(PostItem.fromJson({'id': 4, 'content': 'Halo'}).userId, isNull);
  });

  test('GlowinUser reads counts and embedded posts from the profile response', () {
    final user = GlowinUser.fromJson({
      'id': 1,
      'username': 'nadia',
      'name': 'Nadia',
      'role': 'admin',
      'posts_count': 2,
      'followers_count': 5,
      'following_count': 6,
      'posts': [
        {'id': 9, 'user_id': 1, 'content': 'Cerita'},
        'not a post',
      ],
    });

    expect(user.isAdmin, isTrue);
    expect(user.followersCount, 5);
    expect(user.posts.single.id, 9);
    expect(user.withPosts(const []).posts, isEmpty);
  });
}