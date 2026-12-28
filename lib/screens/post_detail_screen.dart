import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/post_card.dart';
import 'post_form_screen.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({required this.api, required this.postId, super.key});

  final GlowinApi api;
  final int postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late Future<PostItem> _postFuture;

  @override
  void initState() {
    super.initState();
    _postFuture = widget.api.getPost(widget.postId);
  }

  void _reload() {
    setState(() => _postFuture = widget.api.getPost(widget.postId));
  }

  Future<void> _edit(PostItem post) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(api: widget.api, post: post)),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: const Text('Postingan yang dihapus tidak dapat dipulihkan.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.api.deletePost(widget.postId);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Postingan'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              try {
                final post = await _postFuture;
                if (value == 'edit') await _edit(post);
                if (value == 'delete') await _delete();
              } on ApiException catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Hapus')),
            ],
          ),
        ],
      ),
      body: FutureBuilder<PostItem>(
        future: _postFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${snapshot.error}', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    TextButton(onPressed: _reload, child: const Text('Coba lagi')),
                  ],
                ),
              ),
            );
          }
          final post = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              PostCard(post: post, onTap: () {}),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _edit(post),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus'),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 26, 20, 8),
                child: Text(
                  'Aksi edit dan hapus mengikuti izin akun pada server.',
                  style: TextStyle(color: Color(0xFF766E68), fontSize: 12),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}