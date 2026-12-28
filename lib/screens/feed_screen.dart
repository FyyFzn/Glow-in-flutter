import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/post_card.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<PostItem> _posts = [];
  int _currentPage = 0;
  int _lastPage = 1;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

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
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final page = await widget.api.getPosts();
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(page.posts);
        _currentPage = page.currentPage;
        _lastPage = page.lastPage;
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

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || _currentPage >= _lastPage || _error != null) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await widget.api.getPosts(page: _currentPage + 1);
      if (!mounted) return;
      setState(() {
        _posts.addAll(page.posts);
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

  Future<void> _createPost() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(api: widget.api)),
    );
    if (changed == true) await _loadFirstPage();
  }

  Future<void> _openPost(PostItem post) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(api: widget.api, postId: post.id),
      ),
    );
    if (changed == true) await _loadFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('For you', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const Text('Cerita dan dukungan dari komunitasmu', style: TextStyle(color: Color(0xFF766E68), fontSize: 12)),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: _createPost,
                tooltip: 'Buat postingan',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoading && _posts.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadFirstPage,
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 4, bottom: 20),
                    itemCount: _posts.isEmpty ? 1 : _posts.length + (_isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_posts.isEmpty) {
                        return SizedBox(
                          height: 300,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_error == null ? Icons.forum_outlined : Icons.cloud_off_outlined, size: 42, color: const Color(0xFFB7AAA0)),
                                  const SizedBox(height: 12),
                                  Text(
                                    _error ?? 'Belum ada postingan. Jadilah yang pertama berbagi.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Color(0xFF766E68)),
                                  ),
                                  if (_error != null) ...[
                                    const SizedBox(height: 10),
                                    TextButton(onPressed: _loadFirstPage, child: const Text('Coba lagi')),
                                  ],
                                ],
                              ),
                            ),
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
                      return PostCard(post: post, onTap: () => _openPost(post));
                    },
                  ),
                ),
        ),
      ],
    );
  }
}