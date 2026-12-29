import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/models/post.dart';
import 'package:glowin_flutter/models/user_profile.dart';
import 'package:glowin_flutter/widgets/app_session.dart';

/// The UI hides actions Laravel refuses. These tests pin that mapping to the
/// role groups in routes/api.php and the ownership checks in the controllers.
void main() {
  GlowinUser user(String role, {int id = 1}) => GlowinUser(id: id, username: 'u', name: 'U', role: role);

  PostItem post({required int? userId}) => PostItem(
        id: 10,
        userId: userId,
        content: 'x',
        authorName: 'A',
        username: 'a',
        categoryName: '',
        categoryId: null,
        imageUrl: null,
        isAnonymous: false,
        likesCount: 0,
        commentsCount: 0,
        createdAt: null,
      );

  test('a postinger can create posts but not manage categories, likes, or schedules', () {
    final access = RoleAccess(user('postinger'));
    expect(access.canCreatePost, isTrue);
    expect(access.canLike, isFalse);
    expect(access.canManageCategories, isFalse);
    expect(access.canManageSchedules, isFalse);
    expect(access.canCreateBooking, isTrue);
    expect(access.canManageBookings, isFalse);
  });

  test('a spesialis can react and manage schedules and bookings but not create posts', () {
    final access = RoleAccess(user('spesialis'));
    expect(access.canCreatePost, isFalse);
    expect(access.canLike, isTrue);
    expect(access.canManageSchedules, isTrue);
    expect(access.canManageBookings, isTrue);
    expect(access.canCreateBooking, isFalse);
  });

  test('an admin can manage categories and bookings but not create posts or react', () {
    final access = RoleAccess(user('admin'));
    expect(access.canManageCategories, isTrue);
    expect(access.canManageBookings, isTrue);
    expect(access.canCreatePost, isFalse);
    expect(access.canLike, isFalse);
    expect(access.canManageSchedules, isFalse);
  });

  test('post editing is limited to the postinger who owns the post', () {
    // `PUT/DELETE /api/posts/{id}` ada di grup `role:postinger` dan controller
    // menolak selain pemilik, jadi admin pun tidak boleh mengubah postingan.
    expect(RoleAccess(user('postinger', id: 1)).canEditPost(post(userId: 1)), isTrue);
    expect(RoleAccess(user('postinger', id: 2)).canEditPost(post(userId: 1)), isFalse);
    expect(RoleAccess(user('admin', id: 1)).canEditPost(post(userId: 1)), isFalse);
    expect(RoleAccess(user('spesialis', id: 1)).canEditPost(post(userId: 1)), isFalse);
  });

  test('comment deletion is limited to the comment author and admins', () {
    expect(RoleAccess(user('postinger', id: 1)).canDeleteComment(1), isTrue);
    expect(RoleAccess(user('postinger', id: 1)).canDeleteComment(2), isFalse);
    expect(RoleAccess(user('admin', id: 2)).canDeleteComment(1), isTrue);
  });

  test('without a loaded profile no privileged action is offered', () {
    const access = RoleAccess(null);
    expect(access.canCreatePost, isFalse);
    expect(access.canLike, isFalse);
    expect(access.canManageCategories, isFalse);
    expect(access.canEditPost(post(userId: 1)), isFalse);
  });
}
