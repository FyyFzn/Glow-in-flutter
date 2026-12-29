import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import 'glow_ui.dart';

/// Kartu postingan. Struktur dan gaya mengikuti `home.blade.php` +
/// `partials/post-menu.blade.php` + `.tweet-card` di `growincss.css`.
class PostCard extends StatefulWidget {
  const PostCard({
    required this.post,
    required this.onTap,
    this.api,
    this.canLike = false,
    this.onAuthorTap,
    this.currentUserId,
    this.showHandle = false,
    this.canEdit = false,
    this.onEdit,
    this.onDelete,
    this.isFollowing,
    this.onToggleFollow,
    this.followBusy = false,
    super.key,
  });

  final PostItem post;
  final VoidCallback onTap;
  final GlowinApi? api;

  /// Laravel membatasi reaksi ke role `spesialis` (`routes/api.php`).
  final bool canLike;

  /// Membuka profil penulis. Tidak dipakai untuk postingan anonim.
  final VoidCallback? onAuthorTap;

  /// Dipakai untuk membedakan "Anonim (Anda)" dan "Anonim" seperti
  /// `HomeController::anonymizePost`.
  final int? currentUserId;

  /// `home.blade.php` menyembunyikan handle (`display: none`), sedangkan
  /// halaman profil menampilkannya.
  final bool showHandle;

  /// Menu ⋯ (Edit/Delete) hanya untuk pemilik postingan ber-role postinger.
  final bool canEdit;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  /// Pill Follow di header kartu (hanya di feed, untuk penulis lain).
  final bool? isFollowing;
  final VoidCallback? onToggleFollow;
  final bool followBusy;

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  late int _likesCount = widget.post.likesCount;

  /// Daftar postingan tidak memuat status reaksi akun ini, jadi status hanya
  /// diketahui setelah akun menekan reaksi di sesi ini.
  bool _liked = false;
  bool _loading = false;

  Future<void> _toggleLike() async {
    final api = widget.api;
    if (api == null || _loading) return;
    setState(() => _loading = true);
    try {
      if (_liked) {
        final response = await api.unlikePost(widget.post.id);
        if (mounted) setState(() => _applyReaction(response, liked: false));
      } else {
        try {
          final response = await api.likePost(widget.post.id);
          if (mounted) setState(() => _applyReaction(response, liked: true));
        } on ApiException catch (error) {
          // 409: akun sudah pernah bereaksi pada postingan ini.
          if (error.statusCode == 409) {
            if (mounted) setState(() => _liked = true);
          } else {
            rethrow;
          }
        }
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyReaction(Map<String, dynamic> response, {required bool liked}) {
    _liked = liked;
    final count = int.tryParse('${response['count']}');
    if (count != null) {
      _likesCount = count;
    } else {
      _likesCount = liked ? _likesCount + 1 : (_likesCount > 0 ? _likesCount - 1 : 0);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String get _displayName {
    if (!widget.post.isAnonymous) return widget.post.authorName;
    return widget.currentUserId != null && widget.post.userId == widget.currentUserId
        ? 'Anonim (Anda)'
        : 'Anonim';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = AppConfig.resolveUrl(widget.post.imageUrl);
    final post = widget.post;
    final showFollow = widget.isFollowing != null && widget.onToggleFollow != null;

    return GlowCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlowAvatar(
                name: _displayName,
                picture: post.isAnonymous ? null : post.authorPicture,
                size: 44,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: post.isAnonymous ? null : widget.onAuthorTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_displayName, style: GlowText.authorName, maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (widget.showHandle)
                          Text(
                            '@${post.isAnonymous ? 'anonim' : (post.username.isEmpty ? 'glowin' : post.username)}',
                            style: GlowText.handle,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (post.categoryName.isNotEmpty) ...[
                const SizedBox(width: 8),
                GlowTag(post.categoryName),
              ],
              if (showFollow) ...[
                const SizedBox(width: 8),
                GlowFollowButton(
                  following: widget.isFollowing!,
                  busy: widget.followBusy,
                  onPressed: widget.onToggleFollow,
                ),
              ],
              if (widget.canEdit)
                PopupMenuButton<String>(
                  tooltip: 'Menu postingan',
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_horiz, color: GlowColors.action),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: Color(0x26FF6B00)),
                  ),
                  onSelected: (value) {
                    if (value == 'edit') widget.onEdit?.call();
                    if (value == 'delete') widget.onDelete?.call();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18, color: Color(0xFF374151)),
                          SizedBox(width: 10),
                          Text('Edit'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, size: 18, color: Color(0xFF374151)),
                          SizedBox(width: 10),
                          Text('Delete'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(post.content, style: GlowText.body),
          if (imageUrl != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(GlowRadii.media),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 180,
                  color: const Color(0xFFE2E8F0),
                  alignment: Alignment.center,
                  child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF9AA3AF)),
                ),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.only(top: 16, bottom: 14),
            child: Divider(height: 1, color: GlowColors.divider),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _ActionItem(
                  icon: _liked ? Icons.favorite : Icons.favorite_border,
                  count: _likesCount,
                  color: _liked ? const Color(0xFFEF4444) : GlowColors.action,
                  busy: _loading,
                  onTap: widget.canLike ? _toggleLike : null,
                ),
                _ActionItem(
                  icon: Icons.chat_bubble_outline,
                  count: post.commentsCount,
                  onTap: widget.onTap,
                ),
                // Laravel menampilkan ikon share dengan angka 0 dan tanpa aksi.
                const _ActionItem(icon: Icons.share_outlined, count: 0),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionItem extends StatelessWidget {
  const _ActionItem({
    required this.icon,
    required this.count,
    this.color,
    this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final int count;
  final Color? color;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (busy)
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
        else
          Icon(icon, size: 18, color: color ?? GlowColors.action),
        const SizedBox(width: 8),
        Text('$count', style: GlowText.action),
      ],
    );
    if (onTap == null) return content;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2), child: content),
    );
  }
}
