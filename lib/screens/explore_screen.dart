import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import 'post_detail_screen.dart';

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
          post.authorName.toLowerCase().contains(query) ||
          post.categoryName.toLowerCase().contains(query);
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
        posts.addAll(page.posts);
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
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(api: widget.api, postId: post.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final posts = _filteredPosts;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Explore', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari cerita atau kategori...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${_posts.length} postingan dari API',
                style: const TextStyle(fontSize: 12, color: Color(0xFF766E68)),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            TextButton(onPressed: _loadPosts, child: const Text('Coba lagi')),
                          ],
                        ),
                      ),
                    )
                  : posts.isEmpty
                      ? const Center(child: Text('Tidak ada postingan yang cocok.'))
                      : RefreshIndicator(
                          onRefresh: _loadPosts,
                          child: GridView.builder(
                            padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                            physics: const AlwaysScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.78,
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

class _ExploreTile extends StatelessWidget {
  const _ExploreTile({required this.post, required this.onTap});

  final PostItem post;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = _imageUrl(post.imageUrl);
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFEFE8E2)),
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
                      color: const Color(0xFFFFEFE3),
                      child: const Icon(Icons.auto_awesome_outlined, color: Color(0xFFFF6B00), size: 38),
                    )
                  : Image.network(
                      image,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(child: Icon(Icons.image_not_supported_outlined)),
                    ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.content,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, height: 1.25),
                    ),
                    const Spacer(),
                    Text(
                      post.categoryName.isEmpty ? '@${post.username}' : post.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF8A817B), fontSize: 11),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.favorite_border, size: 14, color: Color(0xFFFF6B00)),
                        const SizedBox(width: 4),
                        Text('${post.likesCount}', style: const TextStyle(fontSize: 11)),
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

  String? _imageUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri != null && uri.hasScheme) return value;
    final base = Uri.tryParse(AppConfig.apiBaseUrl);
    if (base == null || base.host.isEmpty) return null;
    final path = value.startsWith('/') ? value : '/$value';
    return base.replace(path: '${base.path}$path').toString();
  }
}