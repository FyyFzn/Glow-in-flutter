import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';

class PostFormScreen extends StatefulWidget {
  const PostFormScreen({required this.api, this.post, super.key});

  final GlowinApi api;
  final PostItem? post;

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _contentController;
  late final TextEditingController _imageController;
  List<GlowinCategory> _categories = [];
  int? _categoryId;
  bool _isAnonymous = false;
  bool _isSaving = false;
  String? _error;

  bool get _isEditing => widget.post != null;

  @override
  void initState() {
    super.initState();
    _contentController = TextEditingController(text: widget.post?.content ?? '');
    _imageController = TextEditingController(text: widget.post?.imageUrl ?? '');
    _categoryId = widget.post?.categoryId;
    _isAnonymous = widget.post?.isAnonymous ?? false;
    _loadCategories();
  }

  @override
  void dispose() {
    _contentController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await widget.api.getCategories();
      if (mounted) setState(() => _categories = categories);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final image = _imageController.text.trim();
      if (_isEditing) {
        await widget.api.updatePost(
          id: widget.post!.id,
          content: _contentController.text.trim(),
          categoryId: _categoryId,
          image: image.isEmpty ? null : image,
          isAnonymous: _isAnonymous,
        );
      } else {
        await widget.api.createPost(
          content: _contentController.text.trim(),
          categoryId: _categoryId,
          image: image.isEmpty ? null : image,
          isAnonymous: _isAnonymous,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = AppSession.of(context).user;
    final imageUrl = _imageController.text.trim();
    return Scaffold(
      // `x-top-header title="Create Post"` / `"Edit Post"`.
      appBar: AppBar(title: Text(_isEditing ? 'Edit Post' : 'Create Post')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            GlowCard(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // `.post-header` + dropdown Public/Anonim (`posts/create.blade.php`).
                  Row(
                    children: [
                      GlowAvatar(name: me?.name ?? 'User', picture: me?.profilePic, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (me?.name.isNotEmpty ?? false) ? me!.name : (me?.username ?? 'User'),
                              style: GlowText.authorName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('@${me?.username ?? 'user'}', style: GlowText.handle),
                          ],
                        ),
                      ),
                      PopupMenuButton<bool>(
                        tooltip: 'Visibilitas',
                        onSelected: (value) => setState(() => _isAnonymous = value),
                        color: Colors.white,
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: false, child: Text('🌐 Public')),
                          PopupMenuItem(value: true, child: Text('🕵️ Anonim')),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4F7FE),
                            borderRadius: BorderRadius.circular(GlowRadii.pill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _isAnonymous ? '🕵️ Anonim' : '🌐 Public',
                                style: _labelStyle.copyWith(fontSize: 13),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down, size: 16, color: GlowColors.textSecondary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contentController,
                    minLines: 5,
                    maxLines: 9,
                    maxLength: 10000,
                    decoration: const InputDecoration(hintText: "What's on your mind?", counterText: ''),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Isi postingan wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  // Dropdown kategori memakai `category_id` yang divalidasi
                  // `Api\PostController` dan ditampilkan `partials/post-category`.
                  const Text('Kategori', style: _labelStyle),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<int?>(
                    initialValue: _categoryId,
                    decoration: const InputDecoration(),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Tanpa kategori')),
                      ..._categories.map(
                        (category) => DropdownMenuItem<int?>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      ),
                    ],
                    onChanged: (value) => setState(() => _categoryId = value),
                  ),
                  const SizedBox(height: 16),
                  const Text('Pilih foto dari folder IMG / URL', style: _labelStyle),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _imageController,
                    keyboardType: TextInputType.url,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(hintText: 'https://...'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final uri = Uri.tryParse(value.trim());
                      return uri == null || !uri.hasScheme ? 'Masukkan URL gambar yang valid.' : null;
                    },
                  ),
                  if (imageUrl.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(GlowRadii.media),
                            child: Image.network(
                              imageUrl,
                              height: 200,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                height: 160,
                                color: const Color(0xFFE2E8F0),
                                alignment: Alignment.center,
                                child: const Icon(Icons.image_not_supported_outlined, color: Color(0xFF9AA3AF)),
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              tooltip: 'Hapus gambar',
                              onPressed: () => setState(() => _imageController.clear()),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(32, 32),
                              ),
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isSaving ? null : () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.button)),
                          ),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _isSaving ? null : _save,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.button)),
                          ),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.send_rounded, size: 18),
                          label: Text(_isEditing ? 'Update Post' : 'Post'),
                        ),
                      ),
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

const _labelStyle = TextStyle(
  fontFamily: GlowText.fontFamily,
  fontSize: 14,
  fontWeight: FontWeight.w500,
  color: GlowColors.textPrimary,
);