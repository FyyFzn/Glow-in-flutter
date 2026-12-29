import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import '../widgets/post_card.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'user_profile_screen.dart';

/// Feed utama. Padanan `home.blade.php` + `HomeController@index`:
/// - tab **For you** / **Following** (`?feed=foryou|following`),
/// - akun ber-username `dummy_*` tidak ditampilkan di Home (hanya di Explore),
/// - kartu memakai `.tweet-card` dengan pill Follow untuk penulis lain.
class FeedScreen extends StatefulWidget {
  const FeedScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<PostItem> _posts = [];
  final Set<int> _followingIds = <int>{};
  final Set<int> _followBusy = <int>{};
  int _currentPage = 0;
  int _lastPage = 1;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  String _feed = 'foryou';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  /// Sama seperti `HomeController@index`: akun `dummy_*` tidak muncul di Home.
  bool _visible(PostItem post) => !post.username.startsWith('dummy_');

  Future<void> _loadFollowingIds() async {
    try {
      final following = await widget.api.getFollowing();
      final ids = (following['following'] as List?)
          ?.whereType<Map>()
          .map((item) => int.tryParse('${item['id']}'))
          .whereType<int>()
          .toSet();
      if (ids != null && mounted) {
        setState(() {
          _followingIds
            ..clear()
            ..addAll(ids);
        });
      }
    } on ApiException {
      // Pill Follow cukup mulai dari keadaan "belum mengikuti".
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      if (_feed == 'following') {
        await _loadFollowing();
      } else {
        final page = await widget.api.getPosts();
        if (!mounted) return;
        setState(() {
          _posts
            ..clear()
            ..addAll(page.posts.where(_visible));
          _currentPage = page.currentPage;
          _lastPage = page.lastPage;
          _isLoading = false;
        });
        // Status Follow di kartu diambil sekali, sama seperti `is_following`
        // yang dihitung `HomeController@index`.
        if (_followingIds.isEmpty) await _loadFollowingIds();
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isLoading = false;
        });
      }
    }
  }

  /// Tab Following tidak punya parameter di `GET /api/posts`, jadi seluruh
  /// halaman diambil lalu disaring memakai daftar `GET /api/profile/following`
  /// (ditambah postingan sendiri), sama seperti `HomeController@index`.
  Future<void> _loadFollowing() async {
    await _loadFollowingIds();
    if (!mounted) return;
    // Dibaca setelah await agar aman bila dipanggil dari initState.
    final me = AppSession.of(context).user?.id;
    final allowed = <int>{..._followingIds, ?me};
    final collected = <PostItem>[];
    var pageNumber = 1;
    var lastPage = 1;
    do {
      final page = await widget.api.getPosts(page: pageNumber);
      collected.addAll(page.posts.where((post) => post.userId != null && allowed.contains(post.userId)));
      lastPage = page.lastPage;
      pageNumber = page.currentPage + 1;
    } while (pageNumber <= lastPage);
    if (!mounted) return;
    setState(() {
      _posts
        ..clear()
        ..addAll(collected);
      _currentPage = lastPage;
      _lastPage = lastPage;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || _currentPage >= _lastPage || _error != null) return;
    if (_feed == 'following') return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await widget.api.getPosts(page: _currentPage + 1);
      if (!mounted) return;
      setState(() {
        _posts.addAll(page.posts.where(_visible));
        _currentPage = page.currentPage;
        _lastPage = page.lastPage;
        _isLoadingMore = false;
      });
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _switchFeed(String feed) {
    if (_feed == feed) return;
    setState(() {
      _feed = feed;
      _posts.clear();
      _currentPage = 0;
      _lastPage = 1;
    });
    _loadFirstPage();
  }

  Future<void> _toggleFollow(int userId) async {
    if (_followBusy.contains(userId)) return;
    setState(() => _followBusy.add(userId));
    final wasFollowing = _followingIds.contains(userId);
    try {
      if (wasFollowing) {
        await widget.api.unfollowUser(userId);
        if (mounted) setState(() => _followingIds.remove(userId));
      } else {
        await widget.api.followUser(userId);
        if (mounted) setState(() => _followingIds.add(userId));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } finally {
      if (mounted) setState(() => _followBusy.remove(userId));
    }
  }


  Future<void> _openPost(PostItem post) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(api: widget.api, postId: post.id)),
    );
    if (changed == true) await _loadFirstPage();
  }

  void _openAuthor(PostItem post) {
    if (post.isAnonymous || post.username.isEmpty) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(api: widget.api, username: post.username)),
    );
  }

  Future<void> _editPost(PostItem post) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(api: widget.api, post: post)),
    );
    if (changed == true) await _loadFirstPage();
  }

  Future<void> _deletePost(PostItem post) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus postingan ini?'),
        content: const Text('Postingan yang dihapus tidak dapat dipulihkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: GlowColors.danger),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deletePost(post.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Postingan berhasil dihapus.')));
      }
      await _loadFirstPage();
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSession.of(context);
    final access = RoleAccess(session.user);
    final me = session.user?.id;

    return Column(
      children: [
        // Top header + tab For you / Following (`.top-header` + `.main-nav-tabs`).
        Container(
          color: GlowColors.card,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _FeedTab(label: 'For you', active: _feed == 'foryou', onTap: () => _switchFeed('foryou')),
              const SizedBox(width: 24),
              _FeedTab(label: 'Following', active: _feed == 'following', onTap: () => _switchFeed('following')),
            ],
          ),
        ),
        const Divider(height: 1, color: GlowColors.hairline),
        Expanded(
          child: _isLoading && _posts.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _error != null && _posts.isEmpty
                  ? GlowError(message: _error!, onRetry: _loadFirstPage)
                  : RefreshIndicator(
                      onRefresh: _loadFirstPage,
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        itemCount: _posts.isEmpty ? 1 : _posts.length + (_isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (_posts.isEmpty) {
                            return SizedBox(
                              height: 320,
                              child: GlowEmpty(
                                icon: Icons.forum_outlined,
                                message: _feed == 'following'
                                    ? 'Belum ada postingan dari akun yang kamu ikuti.'
                                    : 'Belum ada postingan. Jadilah yang pertama berbagi.',
                              ),
                            );
                          }
                          if (index >= _posts.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final post = _posts[index];
                          final isOwner = post.userId == me;
                          final showFollow = !isOwner && !post.isAnonymous && post.userId != null;
                          return PostCard(
                            post: post,
                            api: widget.api,
                            currentUserId: me,
                            canLike: access.canLike,
                            canEdit: access.canEditPost(post),
                            onEdit: () => _editPost(post),
                            onDelete: () => _deletePost(post),
                            onTap: () => _openPost(post),
                            onAuthorTap: () => _openAuthor(post),
                            isFollowing: showFollow ? _followingIds.contains(post.userId) : null,
                            onToggleFollow: showFollow ? () => _toggleFollow(post.userId!) : null,
                            followBusy: post.userId != null && _followBusy.contains(post.userId),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}

/// Tab di header, meniru `.main-nav-tabs .tab` (`border-bottom: 3px` oranye).
class _FeedTab extends StatelessWidget {
  const _FeedTab({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? GlowColors.accentDeep : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: GlowText.fontFamily,
            fontSize: 15,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? GlowColors.accentDeep : GlowColors.navInactive,
          ),
        ),
      ),
    );
  }
}
