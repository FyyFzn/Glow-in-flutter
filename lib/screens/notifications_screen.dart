import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/glow_ui.dart';
import 'post_detail_screen.dart';

/// Notifikasi akun. Padanan `notifications/index.blade.php` + `notification.css`.
///
/// `GET /api/notifications` mengembalikan
/// `{id, user_id, actor_id, type, reference_id, is_read, created_at, actor}`.
/// `type` adalah `like`, `comment`, `follow` atau `system`; `reference_id`
/// adalah id postingan untuk `like` dan `comment`.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final items = await widget.api.getNotifications();
      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });
      // Laravel menandai semua notifikasi sudah dibaca begitu daftar tampil
      // (`notifications/index.blade.php`). Tampilan "belum dibaca" tetap
      // memakai data yang baru diambil.
      if (items.any((item) => item['is_read'] != true)) {
        for (final item in items) {
          if (item['is_read'] == true) continue;
          final id = int.tryParse('${item['id']}');
          if (id == null) continue;
          try {
            await widget.api.markNotificationRead(id);
          } on ApiException {
            // Penanda dibaca bersifat opsional.
          }
        }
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

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['is_read'] == true) return;
    final id = int.tryParse('${item['id']}');
    if (id == null) return;
    try {
      await widget.api.markNotificationRead(id);
      if (mounted) setState(() => item['is_read'] = true);
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await widget.api.markAllNotificationsRead();
      if (mounted) {
        setState(() {
          for (final item in _items) {
            item['is_read'] = true;
          }
        });
      }
      _showMessage('Semua notifikasi ditandai sudah dibaca.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final id = int.tryParse('${item['id']}');
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus notifikasi?'),
        content: const Text('Notifikasi ini akan dihapus permanen.'),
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
      await widget.api.deleteNotification(id);
      if (mounted) setState(() => _items.removeWhere((e) => e['id'] == item['id']));
      _showMessage('Notifikasi berhasil dihapus.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  /// Menandai notifikasi sudah dibaca lalu membuka postingan terkait.
  Future<void> _open(Map<String, dynamic> item) async {
    await _markRead(item);
    final postId = int.tryParse('${item['reference_id']}');
    final type = item['type']?.toString();
    if (postId == null || (type != 'like' && type != 'comment') || !mounted) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(api: widget.api, postId: postId)),
    );
  }

  /// Teks aksi, sama dengan `notifications/index.blade.php`.
  static String _actionText(Map<String, dynamic> item) {
    switch (item['type']?.toString()) {
      case 'like':
        return 'menyukai postinganmu.';
      case 'comment':
        return 'mengomentari postinganmu.';
      case 'follow':
        return 'mulai mengikutimu.';
      default:
        return 'berinteraksi denganmu.';
    }
  }

  static String _actorName(Map<String, dynamic> item) {
    final actor = item['actor'];
    if (actor is Map) {
      final name = actor['name']?.toString().trim();
      if (name != null && name.isNotEmpty) return name;
      final username = actor['username']?.toString();
      if (username != null && username.isNotEmpty) return username;
    }
    return 'Seseorang';
  }

  static String? _actorPicture(Map<String, dynamic> item) {
    final actor = item['actor'];
    if (actor is Map) return actor['profile_pic']?.toString();
    return null;
  }

  /// Format `d/m/Y H.i.s` seperti di Blade.
  static String _timestamp(Map<String, dynamic> item) {
    final raw = item['created_at']?.toString();
    final date = raw == null ? null : DateTime.tryParse(raw);
    if (date == null) return '';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}.${two(date.minute)}.${two(date.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(onPressed: _markAllRead, icon: const Icon(Icons.done_all), tooltip: 'Tandai semua dibaca'),
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Muat ulang'),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      GlowCard(
                        margin: EdgeInsets.zero,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        radius: 12,
                        child: _items.isEmpty
                            ? const GlowEmpty(message: 'Belum ada notifikasi.', icon: Icons.notifications_none)
                            : Column(
                                children: [
                                  for (final item in _items)
                                    _NotificationTile(
                                      name: _actorName(item),
                                      picture: _actorPicture(item),
                                      action: _actionText(item),
                                      timestamp: _timestamp(item),
                                      unread: item['is_read'] != true,
                                      onTap: () => _open(item),
                                      onDelete: () => _delete(item),
                                    ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

/// Item notifikasi: `.notification-item` di `notification.css`.
class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.name,
    required this.picture,
    required this.action,
    required this.timestamp,
    required this.unread,
    required this.onTap,
    required this.onDelete,
  });

  final String name;
  final String? picture;
  final String action;
  final String timestamp;
  final bool unread;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onDelete,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: unread ? GlowColors.unread : Colors.transparent,
          border: const Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlowAvatar(name: name, picture: picture, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: name,
                                style: const TextStyle(
                                  fontFamily: GlowText.fontFamily,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: GlowColors.textPrimary,
                                ),
                              ),
                              const TextSpan(text: ' '),
                              TextSpan(
                                text: action,
                                style: const TextStyle(
                                  fontFamily: GlowText.fontFamily,
                                  fontSize: 15,
                                  height: 1.4,
                                  color: GlowColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(timestamp, style: GlowText.small.copyWith(fontSize: 12)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
