import 'package:flutter/material.dart';

import '../models/post.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import '../widgets/post_card.dart';
import '../widgets/profile_card.dart';
import '../widgets/profile_edit_dialog.dart';
import 'follows_screen.dart';
import 'post_detail_screen.dart';

/// Public profile of another account (`GET /api/users/{username}`) with a
/// follow/unfollow action (`POST`/`DELETE /api/users/{id}/follow`).
///
/// Padanan `profile/show.blade.php`: tombol **Edit Profile** untuk profil
/// sendiri, pill **Follow** + hitungan Following/Followers untuk akun lain.
/// Tombol **Report** milik Laravel belum ada karena hanya punya route web
/// (`GET/POST /report`) tanpa endpoint API.
class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({required this.api, required this.username, super.key});

  final GlowinApi api;
  final String username;

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  GlowinUser? _user;
  bool _isLoading = true;
  bool _isFollowLoading = false;
  bool _isSaving = false;
  bool? _isFollowing;
  String? _error;

  @override
  void initState() {
    super.initState();
    // `_load` membaca `AppSession` lewat context, jadi tunggu frame pertama
    // agar aman dipanggil dari initState.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    final session = AppSession.of(context);
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final user = await widget.api.getUserProfile(widget.username);
      final me = session.user;
      final isOwnProfile = me != null && me.id == user.id;
      final status = isOwnProfile ? null : await widget.api.getFollowStatus(user.id);
      if (!mounted) return;
      setState(() {
        _user = user;
        _isFollowing = status?['is_following'] == true;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _toggleFollow() async {
    final user = _user;
    if (user == null || _isFollowLoading) return;
    setState(() => _isFollowLoading = true);
    try {
      if (_isFollowing == true) {
        await widget.api.unfollowUser(user.id);
        if (mounted) setState(() => _isFollowing = false);
      } else {
        await widget.api.followUser(user.id);
        if (mounted) setState(() => _isFollowing = true);
      }
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isFollowLoading = false);
    }
  }

  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;
    final fields = await showEditProfileDialog(context, user: user);
    if (fields == null || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final updated = await widget.api.updateProfile(fields);
      if (mounted) {
        setState(() => _user = updated.withPosts(user.posts));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profil diperbarui.')));
      }
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Laravel menautkan angka Following/Followers ke `route('following')` dan
  /// `route('followers')`, yaitu daftar milik akun yang sedang login.
  void _openFollows(int tab) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => FollowsScreen(api: widget.api, initialTab: tab)),
    );
  }

  Future<void> _openPost(PostItem post) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(api: widget.api, postId: post.id)),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final me = AppSession.of(context).user;
    final user = _user;
    final access = RoleAccess(me);
    final visiblePosts = user == null
        ? const <PostItem>[]
        : user.posts.where((post) => !(post.isAnonymous && me?.id != user.id)).toList();
    return Scaffold(
      // `x-top-header title="Profile"` di `profile/show.blade.php`.
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorBox(message: _error!, onRetry: _load)
                : user == null
                    ? const SizedBox.shrink()
                    : ListView(
                        padding: const EdgeInsets.all(18),
                        children: [
                          ProfileCard(
                            name: user.name,
                            username: user.username,
                            picture: user.profilePic,
                            headerPic: user.headerPic,
                            bio: user.bio,
                            location: user.location,
                            joined: user.joinedLabel,
                            followersCount: user.followersCount,
                            followingCount: user.followingCount,
                            onFollowers: () => _openFollows(0),
                            onFollowing: () => _openFollows(1),
                            actions: me == null
                                ? null
                                : me.id == user.id
                                    ? FilledButton(
                                        onPressed: _isSaving ? null : _editProfile,
                                        style: FilledButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                          minimumSize: const Size(0, 36),
                                        ),
                                        child: const Text('Edit Profile'),
                                      )
                                    : GlowFollowButton(
                                        following: _isFollowing == true,
                                        busy: _isFollowLoading,
                                        onPressed: _toggleFollow,
                                      ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Postingan',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          // The API returns every post, including anonymous
                          // ones. Anonymous posts do not reveal this author.
                          if (visiblePosts.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: Text(
                                  'No posts yet.',
                                  style: GlowText.small.copyWith(fontSize: 14, color: GlowColors.textSecondary),
                                ),
                              ),
                            )
                          else
                            ...visiblePosts.map(
                              (post) => PostCard(
                                post: post,
                                api: widget.api,
                                currentUserId: me?.id,
                                showHandle: true,
                                canLike: access.canLike,
                                onTap: () => _openPost(post),
                              ),
                            ),
                        ],
                      ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}