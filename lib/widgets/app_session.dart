import 'package:flutter/material.dart';

import '../models/post.dart';
import '../models/user_profile.dart';
import '../services/glowin_api.dart';

/// Makes the signed-in account and the API service available to every route,
/// including screens opened with `Navigator.push` (they are built above the
/// main shell, so constructor parameters alone would not reach them).
///
/// Role-based UI decisions read [user]. The Laravel server remains the
/// authority on what an account may do; the UI only hides actions that would
/// certainly be refused.
class AppSession extends InheritedWidget {
  const AppSession({
    required this.api,
    required this.user,
    required super.child,
    super.key,
  });

  final GlowinApi api;

  /// The signed-in account, or null while its profile is not loaded yet.
  final GlowinUser? user;

  static AppSession of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppSession>();
    assert(scope != null, 'AppSession is missing above this context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppSession oldWidget) => user != oldWidget.user || api != oldWidget.api;
}

/// Role permissions of the signed-in account as enforced by `routes/api.php`.
class RoleAccess {
  const RoleAccess(this.user);

  final GlowinUser? user;

  /// `POST /api/posts` is limited to `role:postinger`.
  bool get canCreatePost => user?.isPostinger ?? false;

  /// `PUT/DELETE /api/posts/{id}` berada di grup `role:postinger`
  /// (`routes/api.php`) dan controller menolak selain pemilik, jadi hanya
  /// pemilik ber-role postinger yang boleh mengubah/menghapus.
  bool canEditPost(PostItem post) =>
      (user?.isPostinger ?? false) && post.userId == user?.id;

  /// Comment deletion is allowed for the comment author or an admin.
  bool canDeleteComment(Object? commentUserId) =>
      (user != null && '$commentUserId' == '${user!.id}') || (user?.isAdmin ?? false);

  /// `POST/PUT/DELETE /api/posts/{id}/like` is limited to `role:spesialis`.
  bool get canLike => user?.isSpesialis ?? false;

  /// Schedule create, update and delete are limited to `role:spesialis`.
  bool get canManageSchedules => user?.isSpesialis ?? false;

  /// `POST /api/bookings` is limited to `role:postinger`.
  bool get canCreateBooking => user?.isPostinger ?? false;

  /// Booking update and delete are allowed for `spesialis` (own schedules)
  /// and `admin`.
  bool get canManageBookings => (user?.isSpesialis ?? false) || (user?.isAdmin ?? false);

  /// Category create, update and delete are limited to `role:admin`.
  bool get canManageCategories => user?.isAdmin ?? false;
}
