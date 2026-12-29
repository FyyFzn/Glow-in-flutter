import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/glow_ui.dart';
import 'post_detail_screen.dart';

/// Halaman Explore. Padanan `explore.blade.php`: pencarian di header, kartu
/// postingan bergambar.
///
/// Laravel menampilkan Explore sebagai daftar kartu; di Flutter dipakai
/// `GridView.builder` agar memenuhi ketentuan TUBES, dengan gaya kartu yang
/// sama (avatar, nama, tag kategori, isi, gambar, aksi).
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<PostItem> _posts = [];
  bool _isLoading = true;
  String? _error;

  List<PostItem> get _filteredPosts {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _posts;
    return _posts.where((post) {
      return post.content.toLowerCase().contains(query) ||
          post.authorName.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final posts = <PostItem>[];
      var pageNumber = 1;
      var lastPage = 1;
      do {
        final page = await widget.api.getPosts(page: pageNumber);
        posts.addAll(page.posts.where((post) => post.imageUrl != null && post.imageUrl!.trim().isNotEmpty));
        lastPage = page.lastPage;
        pageNumber = page.currentPage + 1;
      } while (posts.length < 20 && pageNumber <= lastPage);
      if (mounted) {
        setState(() {
          _posts = posts;
          _isLoading = false;
        });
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

  Future<void> _openPost(PostItem post) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(api: widget.api, postId: post.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final posts = _filteredPosts;
    return Column(
      children: [
        Container(
          color: GlowColors.card,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari postingan atau pengguna...',
                  prefixIcon: const Icon(Icons.search, color: GlowColors.textTertiary, size: 20),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GlowRadii.pill),
                    borderSide: const BorderSide(color: GlowColors.border, width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GlowRadii.pill),
                    borderSide: const BorderSide(color: GlowColors.border, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(GlowRadii.pill),
                    borderSide: const BorderSide(color: GlowColors.accent, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_posts.length} postingan dari API',
                style: GlowText.small.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: GlowColors.hairline),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? GlowError(message: _error!, onRetry: _loadPosts)
                  : posts.isEmpty
                      ? const GlowEmpty(message: 'Tidak ada postingan yang cocok.', icon: Icons.search_off)
                      : RefreshIndicator(
                          onRefresh: _loadPosts,
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                            physics: const AlwaysScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.72,
                            ),
                            itemCount: posts.length,
                            itemBuilder: (context, index) {
                              final post = posts[index];
                              return _ExploreTile(post: post, onTap: () => _openPost(post));
                            },
                          ),
                        ),
        ),
      ],
    );
  }
}

/// Kartu Explore: gaya `.tweet-card` yang dipadatkan untuk grid 2 kolom.
class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.post, required this.onTap});

  final PostItem post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = AppConfig.resolveUrl(post.imageUrl);
    return Container(
      decoration: BoxDecoration(
        color: GlowColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x08000000)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 18, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: image == null
                  ? Container(
                      width: double.infinity,
                      color: const Color(0xFFE2E8F0),
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_outlined, color: Color(0xFF9AA3AF), size: 32),
                    )
                  : Image.network(
                      image,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: const Color(0xFFE2E8F0),
                        alignment: Alignment.center,
                        child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF9AA3AF)),
                      ),
                    ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        GlowAvatar(
                          name: post.authorName,
                          picture: post.isAnonymous ? null : post.authorPicture,
                          size: 22,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GlowText.authorName.copyWith(fontSize: 12.5),
                          ),
                        ),
                        if (post.categoryName.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Flexible(child: GlowTag(post.categoryName)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        post.content,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GlowText.body.copyWith(fontSize: 13, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.favorite_border, size: 14, color: GlowColors.action),
                        const SizedBox(width: 5),
                        Text('${post.likesCount}', style: GlowText.action.copyWith(fontSize: 12)),
                        const SizedBox(width: 14),
                        const Icon(Icons.chat_bubble_outline, size: 14, color: GlowColors.action),
                        const SizedBox(width: 5),
                        Text('${post.commentsCount}', style: GlowText.action.copyWith(fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
