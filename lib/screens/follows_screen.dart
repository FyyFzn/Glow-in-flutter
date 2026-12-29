import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/glow_ui.dart';
import 'user_profile_screen.dart';

/// Followers dan following akun yang login.
///
/// Daftar memakai `GET /api/followers` dan `GET /api/following`. Relasi dapat
/// ditambah, dilihat detailnya, diubah, dan dihapus lewat endpoint CRUD
/// Laravel `/api/followers` dan `/api/following`:
/// - Followers: `follower_id` = pengguna yang mengikuti akun ini.
/// - Following: `following_id` = pengguna yang diikuti akun ini.
class FollowsScreen extends StatefulWidget {
  const FollowsScreen({required this.api, this.initialTab = 0, super.key});

  final GlowinApi api;
  final int initialTab;

  @override
  State<FollowsScreen> createState() => _FollowsScreenState();
}

class _FollowsScreenState extends State<FollowsScreen> {
  List<Map<String, dynamic>> _followers = [];
  List<Map<String, dynamic>> _following = [];
  bool _isLoading = true;
  bool _isSaving = false;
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
      final results = await Future.wait([
        widget.api.getFollowerRelations(),
        widget.api.getFollowingRelations(),
      ]);
      if (!mounted) return;
      setState(() {
        _followers = _list(results[0]['followers']);
        _following = _list(results[1]['following']);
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

  List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) return [];
    return value.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  int _idOf(Map<String, dynamic> user) => int.parse('${user['id']}');

  int? _relationIdOf(Map<String, dynamic> user) => int.tryParse('${user['follow_id']}');

  Future<void> _removeFollower(Map<String, dynamic> user) async {
    final confirmed = await _confirm(
      title: 'Hapus pengikut?',
      message: '@${user['username']} akan dihapus dari daftar pengikutmu.',
      action: 'Hapus',
    );
    if (!confirmed) return;
    await _run(() async {
      final relationId = _relationIdOf(user);
      if (relationId != null) {
        await widget.api.deleteFollowerRelation(relationId);
      } else {
        await widget.api.removeFollower(_idOf(user));
      }
    });
  }

  Future<void> _unfollow(Map<String, dynamic> user) async {
    final confirmed = await _confirm(
      title: 'Berhenti mengikuti?',
      message: 'Kamu tidak lagi mengikuti @${user['username']}.',
      action: 'Berhenti',
    );
    if (!confirmed) return;
    await _run(() async {
      final relationId = _relationIdOf(user);
      if (relationId != null) {
        await widget.api.deleteFollowingRelation(relationId);
      } else {
        await widget.api.unfollowUser(_idOf(user));
      }
    });
  }

  /// Meminta satu ID pengguna untuk tambah/ubah relasi.
  Future<int?> _askUserId({required String title, required String label, int? initial}) {
    return showDialog<int>(
      context: context,
      builder: (_) => _UserIdDialog(title: title, label: label, initial: initial),
    );
  }

  Future<void> _addRelation({required bool followers}) async {
    final userId = await _askUserId(
      title: followers ? 'Tambah pengikut' : 'Tambah mengikuti',
      label: followers ? 'ID pengguna yang mengikuti' : 'ID pengguna yang diikuti',
    );
    if (userId == null) return;
    setState(() => _isSaving = true);
    try {
      if (followers) {
        await widget.api.createFollowerRelation(followerId: userId);
        _showMessage('Pengikut berhasil ditambahkan.');
      } else {
        await widget.api.createFollowingRelation(followingId: userId);
        _showMessage('Akun berhasil diikuti.');
      }
      await _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editRelation(Map<String, dynamic> user, {required bool followers}) async {
    final relationId = _relationIdOf(user);
    if (relationId == null) {
      _showMessage('ID relasi tidak tersedia pada data ini.');
      return;
    }
    final currentId = int.tryParse('${followers ? user['follower_id'] : user['following_id']}') ?? _idOf(user);
    final userId = await _askUserId(
      title: followers ? 'Ubah pengikut' : 'Ubah mengikuti',
      label: followers ? 'ID pengguna baru (pengikut)' : 'ID pengguna baru (diikuti)',
      initial: currentId,
    );
    if (userId == null) return;
    setState(() => _isSaving = true);
    try {
      if (followers) {
        await widget.api.updateFollowerRelation(id: relationId, followerId: userId);
        _showMessage('Relasi pengikut diperbarui.');
      } else {
        await widget.api.updateFollowingRelation(id: relationId, followingId: userId);
        _showMessage('Relasi mengikuti diperbarui.');
      }
      await _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showDetail(Map<String, dynamic> user, {required bool followers}) async {
    final relationId = _relationIdOf(user);
    if (relationId == null) {
      _showMessage('ID relasi tidak tersedia pada data ini.');
      return;
    }
    try {
      final detail = followers
          ? await widget.api.getFollowerRelation(relationId)
          : await widget.api.getFollowingRelation(relationId);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Detail Relasi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detailLine('ID relasi', '${detail['follow_id'] ?? relationId}'),
              _detailLine('Pengikut', _person(detail['follower'])),
              _detailLine('Mengikuti', _person(detail['following'])),
              _detailLine('Tanggal', _date(detail['followed_at'] ?? detail['created_at'])),
            ],
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
          ],
        ),
      );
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

  static String _person(Object? value) {
    if (value is! Map) return '-';
    final name = value['name']?.toString().trim() ?? '';
    final username = value['username']?.toString() ?? '';
    if (name.isNotEmpty && username.isNotEmpty) return '$name (@$username)';
    return name.isNotEmpty ? name : (username.isNotEmpty ? '@$username' : '-');
  }

  static String _date(Object? raw) {
    final date = raw == null ? null : DateTime.tryParse(raw.toString())?.toLocal();
    if (date == null) return '-';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year} ${two(date.hour)}.${two(date.minute)}';
  }

  Future<bool> _confirm({required String title, required String message, required String action}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: GlowColors.danger),
            child: Text(action),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openProfile(Map<String, dynamic> user) {
    final username = user['username']?.toString();
    if (username == null || username.isEmpty) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => UserProfileScreen(api: widget.api, username: username)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Followers & Following'),
          actions: [
            IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Muat ulang'),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Followers'),
              Tab(text: 'Following'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? GlowError(message: _error!, onRetry: _load)
                : TabBarView(
                    children: [
                      _RelationTab(
                        users: _followers,
                        emptyText: 'Belum ada pengikut.',
                        addLabel: 'Tambah Pengikut',
                        actionLabel: 'Hapus',
                        busy: _isSaving,
                        onAdd: () => _addRelation(followers: true),
                        onAction: _removeFollower,
                        onEdit: (user) => _editRelation(user, followers: true),
                        onDetail: (user) => _showDetail(user, followers: true),
                        onOpen: _openProfile,
                      ),
                      _RelationTab(
                        users: _following,
                        emptyText: 'Belum mengikuti siapa pun.',
                        addLabel: 'Tambah Mengikuti',
                        actionLabel: 'Berhenti mengikuti',
                        busy: _isSaving,
                        onAdd: () => _addRelation(followers: false),
                        onAction: _unfollow,
                        onEdit: (user) => _editRelation(user, followers: false),
                        onDetail: (user) => _showDetail(user, followers: false),
                        onOpen: _openProfile,
                      ),
                    ],
                  ),
      ),
    );
  }
}

/// Dialog input ID pengguna. Controller dimiliki State agar baru dibuang
/// setelah animasi dialog selesai.
class _UserIdDialog extends StatefulWidget {
  const _UserIdDialog({required this.title, required this.label, this.initial});

  final String title;
  final String label;
  final int? initial;

  @override
  State<_UserIdDialog> createState() => _UserIdDialogState();
}

class _UserIdDialogState extends State<_UserIdDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial?.toString() ?? '');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final id = int.tryParse(_controller.text.trim());
    if (id == null || id < 1) {
      setState(() => _error = 'ID pengguna harus berupa angka positif.');
      return;
    }
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(labelText: widget.label, errorText: _error),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _RelationTab extends StatelessWidget {
  const _RelationTab({
    required this.users,
    required this.emptyText,
    required this.addLabel,
    required this.actionLabel,
    required this.busy,
    required this.onAdd,
    required this.onAction,
    required this.onEdit,
    required this.onDetail,
    required this.onOpen,
  });

  final List<Map<String, dynamic>> users;
  final String emptyText;
  final String addLabel;
  final String actionLabel;
  final bool busy;
  final VoidCallback onAdd;
  final void Function(Map<String, dynamic> user) onAction;
  final void Function(Map<String, dynamic> user) onEdit;
  final void Function(Map<String, dynamic> user) onDetail;
  final void Function(Map<String, dynamic> user) onOpen;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy ? null : onAdd,
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: Text(addLabel),
            ),
          ),
        ),
        Expanded(
          child: _UserList(
            users: users,
            emptyText: emptyText,
            actionLabel: actionLabel,
            onAction: onAction,
            onEdit: onEdit,
            onDetail: onDetail,
            onOpen: onOpen,
          ),
        ),
      ],
    );
  }
}

class _UserList extends StatelessWidget {
  const _UserList({
    required this.users,
    required this.emptyText,
    required this.actionLabel,
    required this.onAction,
    required this.onEdit,
    required this.onDetail,
    required this.onOpen,
  });

  final List<Map<String, dynamic>> users;
  final String emptyText;
  final String actionLabel;
  final void Function(Map<String, dynamic> user) onAction;
  final void Function(Map<String, dynamic> user) onEdit;
  final void Function(Map<String, dynamic> user) onDetail;
  final void Function(Map<String, dynamic> user) onOpen;

  @override
  Widget build(BuildContext context) {
    if (users.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            GlowEmpty(message: emptyText, icon: Icons.people_outline),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: users.length,
      itemBuilder: (context, index) {
        final user = users[index];
        final name = user['name']?.toString() ?? '';
        final avatar = user['avatar']?.toString();
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x08000000)),
          ),
          child: Material(
            color: Colors.transparent,
            child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: GlowAvatar(name: name.isEmpty ? '@${user['username']}' : name, picture: avatar, size: 44),
            title: Text(
              name.isEmpty ? '@${user['username']}' : name,
              style: GlowText.authorName,
            ),
            subtitle: Text('@${user['username']}', style: GlowText.handle),
            onTap: () => onOpen(user),
            trailing: PopupMenuButton<String>(
              tooltip: 'Aksi relasi',
              icon: const Icon(Icons.more_vert, color: GlowColors.action),
              onSelected: (value) {
                if (value == 'detail') onDetail(user);
                if (value == 'edit') onEdit(user);
                if (value == 'delete') onAction(user);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'detail', child: Text('Detail')),
                const PopupMenuItem(value: 'edit', child: Text('Ubah')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(actionLabel, style: const TextStyle(color: GlowColors.danger)),
                ),
              ],
            ),
          ),
          ),
        );
      },
    );
  }
}
