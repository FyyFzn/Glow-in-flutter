import 'package:flutter/material.dart';

import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import '../widgets/post_card.dart';
import 'post_form_screen.dart';
import 'user_profile_screen.dart';

/// Detail postingan. Padanan `comments/detail.blade.php` + `detail.css`:
/// kartu postingan di atas, lalu kartu komentar dengan input
/// "Tambahkan komentar...".
class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({required this.api, required this.postId, super.key});

  final GlowinApi api;
  final int postId;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late Future<PostItem> _postFuture;
  late Future<List<Map<String, dynamic>>> _commentsFuture;
  final _commentController = TextEditingController();
  bool _sendingComment = false;

  @override
  void initState() {
    super.initState();
    _postFuture = widget.api.getPost(widget.postId);
    _commentsFuture = widget.api.getComments(widget.postId);
  }

  void _reload() {
    setState(() {
      _postFuture = widget.api.getPost(widget.postId);
      _commentsFuture = widget.api.getComments(widget.postId);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? GlowColors.danger : GlowColors.textPrimary,
        ),
      );
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _sendingComment) return;
    setState(() => _sendingComment = true);
    try {
      await widget.api.createComment(postId: widget.postId, text: text);
      _commentController.clear();
      _showMessage('Komentar terkirim.');
      // Postingan sekarang punya satu komentar lebih.
      if (mounted) {
        setState(() {
          _commentsFuture = widget.api.getComments(widget.postId);
          _postFuture = widget.api.getPost(widget.postId);
        });
      }
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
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
      await widget.api.deletePost(widget.postId);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _deleteComment(int commentId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus komentar?'),
        content: const Text('Komentar yang dihapus tidak dapat dipulihkan.'),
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
      await widget.api.deleteComment(commentId);
      _showMessage('Komentar dihapus.');
      if (mounted) setState(() => _commentsFuture = widget.api.getComments(widget.postId));
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  Future<void> _editComment(int commentId, String currentText) async {
    final controller = TextEditingController(text: currentText);
    final changed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah komentar'),
        content: TextField(
          controller: controller,
          maxLength: 1000,
          maxLines: 4,
          decoration: const InputDecoration(hintText: 'Komentar'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (changed != true) return;
    final text = controller.text.trim();
    if (text.isEmpty) {
      _showMessage('Komentar tidak boleh kosong.', isError: true);
      return;
    }
    try {
      await widget.api.updateComment(commentId: commentId, text: text);
      _showMessage('Komentar diperbarui.');
      if (mounted) setState(() => _commentsFuture = widget.api.getComments(widget.postId));
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    }
  }

  void _openAuthor(PostItem post) {
    if (post.isAnonymous || post.username.isEmpty) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(api: widget.api, username: post.username)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSession.of(context);
    final access = RoleAccess(session.user);
    return Scaffold(
      appBar: AppBar(title: const Text('Postingan')),
      body: FutureBuilder<PostItem>(
        future: _postFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return GlowError(message: '${snapshot.error}', onRetry: _reload);
          }
          final post = snapshot.data!;
          final canEdit = access.canEditPost(post);
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(top: 8, bottom: 28),
              children: [
                PostCard(
                  post: post,
                  api: widget.api,
                  currentUserId: session.user?.id,
                  showHandle: true,
                  canLike: access.canLike,
                  canEdit: canEdit,
                  onEdit: () => _edit(post),
                  onDelete: _delete,
                  onTap: () {},
                  onAuthorTap: () => _openAuthor(post),
                ),
                // `.detail-interaction-card`: daftar komentar + input.
                GlowCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: EdgeInsets.zero,
                  radius: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
                        child: Text('Komentar', style: GlowText.sectionTitle),
                      ),
                      const Divider(height: 1, color: GlowColors.divider),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _commentsFuture,
                        builder: (context, comments) {
                          if (comments.hasError) {
                            return Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  Text('Komentar gagal dimuat: ${comments.error}', textAlign: TextAlign.center),
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _commentsFuture = widget.api.getComments(widget.postId),
                                    ),
                                    child: const Text('Coba lagi'),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (!comments.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(20),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          if (comments.data!.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(20),
                              child: Text(
                                'Belum ada komentar.',
                                style: TextStyle(color: GlowColors.textSecondary, fontSize: 14),
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (final item in comments.data!) _CommentTile(
                                item: item,
                                canEdit: access.canDeleteComment(item['user_id']),
                                canDelete: access.canDeleteComment(item['user_id']),
                                onEdit: () {
                                  final id = int.tryParse('${item['id']}');
                                  if (id != null) _editComment(id, item['comment_text']?.toString() ?? '');
                                },
                                onDelete: () {
                                  final id = int.tryParse('${item['id']}');
                                  if (id != null) _deleteComment(id);
                                },
                              ),
                            ],
                          );
                        },
                      ),
                      const Divider(height: 1, color: GlowColors.divider),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentController,
                                maxLength: 1000,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _sendComment(),
                                decoration: const InputDecoration(
                                  hintText: 'Tambahkan komentar...',
                                  counterText: '',
                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: _sendingComment ? null : _sendComment,
                              tooltip: 'Kirim komentar',
                              icon: _sendingComment
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.send_outlined, color: GlowColors.accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Kartu komentar di dalam `.detail-comments-list`.
class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.item,
    required this.canEdit,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
  });

  final Map<String, dynamic> item;
  final bool canEdit;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final user = item['user'];
    final name = user is Map ? (user['name']?.toString() ?? '') : '';
    final picture = user is Map ? user['profile_pic']?.toString() : null;
    final text = item['comment_text']?.toString() ?? '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GlowAvatar(name: name.isEmpty ? 'Pengguna' : name, picture: picture, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name.isEmpty ? 'Pengguna' : name, style: GlowText.authorName.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(text, style: GlowText.body.copyWith(fontSize: 14)),
              ],
            ),
          ),
          if (canEdit)
            IconButton(
              tooltip: 'Ubah komentar',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined, size: 20, color: GlowColors.textSecondary),
            ),
          if (canDelete)
            IconButton(
              tooltip: 'Hapus komentar',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline, size: 20, color: GlowColors.danger),
            ),
        ],
      ),
    );
  }
}
