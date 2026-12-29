import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/app_config.dart';
import '../models/post.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/post_card.dart';
import '../widgets/profile_card.dart';
import '../widgets/profile_edit_dialog.dart';
import 'follows_screen.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.api,
    required this.onLogout,
    this.user,
    this.onUserChanged,
    super.key,
  });

  final GlowinApi api;
  final Future<void> Function() onLogout;

  /// Profile already loaded by the app, if any. The screen fetches it itself
  /// when null (e.g. the server was unreachable at startup).
  final GlowinUser? user;
  final void Function(GlowinUser user)? onUserChanged;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  GlowinUser? _user;
  bool _isLoading = false;
  String? _error;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    if (user == null) {
      _load();
    } else {
      _user = user;
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final user = await widget.api.getProfile();
      _apply(user);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _isLoading = false;
        });
      }
    }
  }

  /// Shows [user] on this screen and tells the app, which uses the role to
  /// decide which navigation and actions are available.
  void _apply(GlowinUser user, {List<PostItem>? keepPosts}) {
    final merged = keepPosts == null ? user : user.withPosts(keepPosts);
    if (mounted) {
      setState(() {
        _user = merged;
        _isLoading = false;
        _error = null;
      });
    }
    widget.onUserChanged?.call(merged);
  }

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editProfile() async {
    final current = _user;
    if (current == null) return;
    final fields = await showEditProfileDialog(context, user: current);
    if (fields == null || !mounted) return;
    setState(() => _isSaving = true);
    try {
      final updated = await widget.api.updateProfile(fields);
      _apply(updated, keepPosts: current.posts);
      _showMessage('Profil diperbarui.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _uploadAvatar() async {
    final picker = ImagePicker();
    final XFile? file;
    try {
      file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1024, imageQuality: 85);
    } catch (error) {
      _showMessage('Tidak dapat membuka galeri: $error');
      return;
    }
    if (file == null) return;
    setState(() => _isSaving = true);
    try {
      final updated = await widget.api.uploadAvatar(file.path);
      _apply(updated, keepPosts: _user?.posts ?? const []);
      _showMessage('Avatar diunggah.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteAvatar() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus avatar?'),
        content: const Text('Foto profil akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _isSaving = true);
    try {
      final updated = await widget.api.deleteAvatar();
      _apply(updated, keepPosts: _user?.posts ?? const []);
      _showMessage('Avatar dihapus.');
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Deletes the account (`DELETE /api/profile`, requires the password).
  Future<void> _deleteAccount() async {
    final passwordController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus akun?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Akun, postingan, komentar, dan pesan Anda akan dihapus permanen.'),
            const SizedBox(height: 12),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password saat ini'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus akun'),
          ),
        ],
      ),
    );
    final password = passwordController.text;
    passwordController.dispose();
    if (confirmed != true) return;
    setState(() => _isSaving = true);
    try {
      await widget.api.deleteAccount(password: password);
      if (mounted) await widget.onLogout();
    } on ApiException catch (error) {
      _showMessage(error.message);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Glowin?'),
        content: const Text('Token sesi akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (confirm == true) await widget.onLogout();
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final password = TextEditingController();
    final confirm = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ubah password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: current, obscureText: true, decoration: const InputDecoration(labelText: 'Password saat ini')),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru')),
            TextField(controller: confirm, obscureText: true, decoration: const InputDecoration(labelText: 'Konfirmasi')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.api.updatePassword(
        currentPassword: current.text,
        password: password.text,
        confirmation: confirm.text,
      );
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password diperbarui.')));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _openOwnPost(PostItem post) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PostDetailScreen(api: widget.api, postId: post.id)),
    );
    if (mounted) _load();
  }

  Future<void> _editOwnPost(PostItem post) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(api: widget.api, post: post)),
    );
    if (changed == true && mounted) _load();
  }

  Future<void> _deleteOwnPost(PostItem post) async {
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
      await widget.api.deletePost(post.id);
      _showMessage('Postingan berhasil dihapus.');
      if (mounted) _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final access = RoleAccess(AppSession.of(context).user);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Akun & pengaturan', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else if (user == null && _error != null)
          Column(
            children: [
              Text(_error!, textAlign: TextAlign.center),
              TextButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          )
        else if (user != null) ...[
          ProfileCard(
            name: user.name,
            username: user.username,
            picture: user.profilePic,
            headerPic: user.headerPic,
            bio: user.bio,
            location: user.location,
            joined: user.joinedLabel,
            postsCount: user.postsCount,
            followersCount: user.followersCount,
            followingCount: user.followingCount,
            onFollowers: () => _openFollows(0),
            onFollowing: () => _openFollows(1),
            actions: FilledButton(
              onPressed: _isSaving ? null : _editProfile,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                minimumSize: const Size(0, 36),
              ),
              child: const Text('Edit Profile'),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
            TextButton(onPressed: _load, child: const Text('Coba lagi')),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(onPressed: _isSaving ? null : _uploadAvatar, child: const Text('Unggah avatar')),
              OutlinedButton(onPressed: _isSaving ? null : _deleteAvatar, child: const Text('Hapus avatar')),
              Chip(
                label: Text('Role: ${user.role}', style: GlowText.small.copyWith(fontSize: 12)),
                backgroundColor: const Color(0xFFF8F9FA),
                side: const BorderSide(color: GlowColors.cardBorder),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text('Postingan saya', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              IconButton(onPressed: _load, tooltip: 'Muat ulang', icon: const Icon(Icons.refresh)),
            ],
          ),
          if (user.posts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Belum ada postingan.', style: TextStyle(color: GlowColors.textSecondary)),
            )
          else
            ...user.posts.map(
              (post) => PostCard(
                post: post,
                api: widget.api,
                currentUserId: user.id,
                showHandle: true,
                canLike: access.canLike,
                canEdit: access.canEditPost(post),
                onEdit: () => _editOwnPost(post),
                onDelete: () => _deleteOwnPost(post),
                onTap: () => _openOwnPost(post),
              ),
            ),
        ],
        const SizedBox(height: 18),
        _ServerCard(),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _changePassword,
          icon: const Icon(Icons.lock_outline),
          label: const Text('Ubah password'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isSaving ? null : _confirmLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
        ),
        if (user != null) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isSaving ? null : _deleteAccount,
            icon: const Icon(Icons.person_remove_outlined),
            label: const Text('Hapus akun'),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
          ),
        ],
      ],
    );
  }

  void _openFollows(int tab) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => FollowsScreen(api: widget.api, initialTab: tab)),
    ).then((_) {
      if (mounted) _load();
    });
  }
}

class _ServerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(AppConfig.apiBaseUrl)?.host;
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: GlowColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Server API', style: TextStyle(color: GlowColors.textSecondary, fontSize: 12)),
            const SizedBox(height: 4),
            SelectableText(
              host == null || host.isEmpty ? 'Belum dikonfigurasi' : AppConfig.apiBaseUrl,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}