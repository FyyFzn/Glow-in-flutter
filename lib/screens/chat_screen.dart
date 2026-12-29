import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import 'user_profile_screen.dart';

/// Contact list (`GET /api/chat-users`). Each row shows the follow state and
/// opens the conversation with that account.
class ChatScreen extends StatefulWidget {
  const ChatScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late Future<List<Map<String, dynamic>>> _users = _loadUsers();
  final Map<int, bool> _following = {};
  final Set<int> _followLoading = <int>{};
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Sama dengan filter di `chat/index.blade.php`: nama atau username.
  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> users) {
    final term = _query.trim().toLowerCase();
    if (term.isEmpty) return users;
    return users.where((user) {
      final name = (user['name']?.toString() ?? '').toLowerCase();
      final username = (user['username']?.toString() ?? '').toLowerCase();
      return name.contains(term) || username.contains(term);
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _loadUsers() async {
    final users = await widget.api.getChatUsers();
    // One request returns every account this user follows.
    try {
      final following = await widget.api.getFollowing();
      final ids = (following['following'] as List?)
              ?.whereType<Map>()
              .map((item) => int.tryParse('${item['id']}'))
              .whereType<int>()
              .toSet();
      if (mounted && ids != null) {
        setState(() {
          _following
            ..clear()
            ..addEntries(ids.map((id) => MapEntry(id, true)));
        });
      }
    } on ApiException {
      // Follow buttons just start in the "not following" state.
    }
    return users;
  }

  Future<void> _toggleFollow(int userId) async {
    if (_followLoading.contains(userId)) return;
    setState(() => _followLoading.add(userId));
    try {
      if (_following[userId] == true) {
        await widget.api.unfollowUser(userId);
        if (mounted) setState(() => _following[userId] = false);
      } else {
        await widget.api.followUser(userId);
        if (mounted) setState(() => _following[userId] = true);
      }
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _followLoading.remove(userId));
    }
  }

  void _openConversation(Map<String, dynamic> user) {
    final id = int.tryParse('${user['id']}');
    if (id == null) return;
    final name = _displayName(user);
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationScreen(
          api: widget.api,
          userId: id,
          name: name,
          currentUserId: AppSession.of(context).user?.id,
        ),
      ),
    );
  }

  void _openProfile(Map<String, dynamic> user) {
    final username = user['username']?.toString();
    if (username == null || username.isEmpty) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(api: widget.api, username: username)),
    ).then((_) {
      if (mounted) setState(() => _users = _loadUsers());
    });
  }

  static String _displayName(Map<String, dynamic> user) {
    final name = user['name']?.toString().trim();
    final username = user['username']?.toString();
    if (name != null && name.isNotEmpty) return name;
    return (username != null && username.isNotEmpty) ? username : 'Pengguna';
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
        future: _users,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _Message(
              message: 'Gagal memuat kontak: ${snapshot.error}',
              onRetry: () => setState(() => _users = _loadUsers()),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final users = snapshot.data!;
          final contacts = _filtered(users);
          return Column(
            children: [
              // `.search-bar` di `chat/index.blade.php`.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Search chats...',
                    prefixIcon: const Icon(Icons.search, size: 20, color: GlowColors.textTertiary),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const Divider(height: 1, color: GlowColors.hairline),
              Expanded(
                child: users.isEmpty
                    ? _Message(
                        message: 'Belum ada kontak',
                        onRetry: () => setState(() => _users = _loadUsers()),
                      )
                    : contacts.isEmpty
                        ? const Center(
                            child: Text('Belum ada kontak', style: TextStyle(color: GlowColors.textSecondary)),
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              setState(() => _users = _loadUsers());
                              await _users;
                            },
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              itemCount: contacts.length,
                              itemBuilder: (context, index) {
                                final user = contacts[index];
                                final id = int.tryParse('${user['id']}');
                                final name = _displayName(user);
                                final username = user['username']?.toString() ?? '';
                                return InkWell(
                                  onTap: () => _openConversation(user),
                                  onLongPress: () => _openProfile(user),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    decoration: const BoxDecoration(
                                      border: Border(bottom: BorderSide(color: Color(0xFFF0F0F0))),
                                    ),
                                    child: Row(
                                      children: [
                                        GlowAvatar(name: name, size: 44),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontFamily: GlowText.fontFamily,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15,
                                                  color: GlowColors.textPrimary,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                (user['is_booking_contact']?.toString() == '1')
                                                    ? 'Booking konsultasi · @$username'
                                                    : '@$username',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GlowText.small,
                                              ),
                                            ],
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: id == null ? null : () => _toggleFollow(id),
                                          style: TextButton.styleFrom(
                                            foregroundColor: id != null && _following[id] == true
                                                ? GlowColors.textSecondary
                                                : GlowColors.accent,
                                            padding: const EdgeInsets.symmetric(horizontal: 10),
                                            minimumSize: const Size(0, 32),
                                          ),
                                          child: id != null && _followLoading.contains(id)
                                              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                              : Text(id != null && _following[id] == true ? 'Following' : 'Follow'),
                                        ),
                                        IconButton(
                                          tooltip: 'Profil',
                                          onPressed: () => _openProfile(user),
                                          icon: const Icon(Icons.person_outline, size: 20, color: GlowColors.action),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          );
        },
      );
}

/// Waktu pesan `HH.mm`, sama dengan
/// `new Date(msg.created_at).toLocaleTimeString('id-ID', { hour: '2-digit', minute: '2-digit' })`
/// di `chat/index.blade.php`.
String _time(String? raw) {
  final date = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
  if (date == null) return '';
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(date.hour)}.${two(date.minute)}';
}

class _Message extends StatelessWidget {
  const _Message({required this.message, required this.onRetry});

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

/// Dialog edit pesan. Controller dimiliki State agar baru dibuang setelah
/// animasi dialog selesai.
class _MessageEditDialog extends StatefulWidget {
  const _MessageEditDialog({required this.initial});

  final String initial;

  @override
  State<_MessageEditDialog> createState() => _MessageEditDialogState();
}

class _MessageEditDialogState extends State<_MessageEditDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Pesan wajib diisi.');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit pesan'),
      content: TextField(
        controller: _controller,
        maxLines: 4,
        maxLength: 1000,
        decoration: InputDecoration(errorText: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

/// Conversation with one account (`GET /api/messages?user_id={id}`).
class ConversationScreen extends StatefulWidget {
  const ConversationScreen({
    required this.api,
    required this.userId,
    required this.name,
    required this.currentUserId,
    super.key,
  });

  final GlowinApi api;
  final int userId;
  final String name;

  /// Id of the signed-in account; messages sent by it are aligned right.
  final int? currentUserId;

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _controller = TextEditingController();
  late Future<List<GlowinMessage>> _messages = widget.api.getMessages(userId: widget.userId);
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.api.createMessage(receiverId: widget.userId, message: text);
      _controller.clear();
      if (mounted) setState(() => _messages = widget.api.getMessages(userId: widget.userId));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _reload() {
    if (mounted) setState(() => _messages = widget.api.getMessages(userId: widget.userId));
  }

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _detailTime(String? raw) {
    final date = raw == null ? null : DateTime.tryParse(raw)?.toLocal();
    if (date == null) return '-';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}.${two(date.minute)}';
  }

  /// Membuka detail pesan dari `GET /api/messages/{id}`. Pesan milik sendiri
  /// dapat diedit atau dihapus (Laravel membatasi edit/hapus ke pengirim).
  Future<void> _openMessage(GlowinMessage message) async {
    try {
      final detail = await widget.api.getMessage(message.id);
      if (!mounted) return;
      final isMine = widget.currentUserId != null && detail.senderId == widget.currentUserId;
      final action = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Detail Pesan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailLine('ID pesan', '${detail.id}'),
              _detailLine('Pengirim', 'ID ${detail.senderId}'),
              _detailLine('Penerima', 'ID ${detail.receiverId}'),
              _detailLine('Waktu', _detailTime(detail.createdAt)),
              _detailLine('Isi pesan', detail.message),
            ],
          ),
          actions: [
            if (isMine)
              TextButton(onPressed: () => Navigator.pop(context, 'edit'), child: const Text('Edit')),
            if (isMine)
              TextButton(
                onPressed: () => Navigator.pop(context, 'delete'),
                child: const Text('Hapus', style: TextStyle(color: GlowColors.danger)),
              ),
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          ],
        ),
      );
      if (action == 'edit') await _editMessage(detail);
      if (action == 'delete') await _deleteMessage(detail);
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  static Widget _detailLine(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: GlowText.small.copyWith(fontSize: 12)),
            const SizedBox(height: 2),
            Text(value, style: GlowText.body.copyWith(fontSize: 14)),
          ],
        ),
      );

  Future<void> _editMessage(GlowinMessage message) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _MessageEditDialog(initial: message.message),
    );
    if (text == null) return;
    try {
      await widget.api.updateMessage(id: message.id, message: text);
      _reload();
      _showMessage('Pesan diperbarui.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _deleteMessage(GlowinMessage message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pesan?'),
        content: const Text('Pesan yang dihapus tidak dapat dipulihkan.'),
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
      await widget.api.deleteMessage(message.id);
      _reload();
      _showMessage('Pesan dihapus.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: Column(children: [
          Expanded(
            child: FutureBuilder<List<GlowinMessage>>(
              future: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Message(
                    message: 'Gagal memuat pesan: ${snapshot.error}',
                    onRetry: () => setState(() => _messages = widget.api.getMessages(userId: widget.userId)),
                  );
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final messages = snapshot.data!;
                if (messages.isEmpty) {
                  // `chat/index.blade.php`: "Belum ada pesan. Mulai percakapan sekarang!"
                  return const Center(child: Text('Belum ada pesan. Mulai percakapan sekarang!'));
                }
                final me = widget.currentUserId;
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _messages = widget.api.getMessages(userId: widget.userId));
                    await _messages;
                  },
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final message in messages)
                        Align(
                          alignment: (me != null && message.senderId == me) ? Alignment.centerRight : Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: () => _openMessage(message),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            constraints: const BoxConstraints(maxWidth: 280),
                            decoration: BoxDecoration(
                              color: (me != null && message.senderId == me) ? GlowColors.accent : Colors.white,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(16),
                                topRight: const Radius.circular(16),
                                bottomLeft: Radius.circular((me != null && message.senderId == me) ? 16 : 4),
                                bottomRight: Radius.circular((me != null && message.senderId == me) ? 4 : 16),
                              ),
                              border: Border.all(color: const Color(0x0A000000)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  message.message,
                                  style: GlowText.body.copyWith(
                                    fontSize: 14,
                                    color: (me != null && message.senderId == me) ? Colors.white : GlowColors.postBody,
                                  ),
                                ),
                                if (_time(message.createdAt).isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _time(message.createdAt),
                                    style: TextStyle(
                                      fontFamily: GlowText.fontFamily,
                                      fontSize: 11,
                                      color: (me != null && message.senderId == me)
                                          ? Colors.white70
                                          : GlowColors.textTertiary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLength: 5000,
                    decoration: const InputDecoration(hintText: 'Type your message here...', counterText: ''),
                  ),
                ),
                IconButton(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send),
                ),
              ]),
            ),
          ),
        ]),
      );
}
