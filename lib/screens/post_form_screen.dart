import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/post.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';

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
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit postingan' : 'Buat postingan')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            TextFormField(
              controller: _contentController,
              minLines: 5,
              maxLines: 9,
              maxLength: 5000,
              decoration: const InputDecoration(
                labelText: 'Apa yang ingin kamu bagikan?',
                alignLabelWithHint: true,
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Isi postingan wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Kategori'),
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
            const SizedBox(height: 14),
            TextFormField(
              controller: _imageController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL gambar (opsional)',
                prefixIcon: Icon(Icons.image_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return null;
                final uri = Uri.tryParse(value.trim());
                return uri == null || !uri.hasScheme ? 'Masukkan URL gambar yang valid.' : null;
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Posting secara anonim'),
              value: _isAnonymous,
              onChanged: (value) => setState(() => _isAnonymous = value),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(_isEditing ? 'Simpan perubahan' : 'Publikasikan'),
            ),
          ],
        ),
      ),
    );
  }
}