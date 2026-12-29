import 'package:flutter/material.dart';

import '../models/category.dart';
import 'booking_screen.dart';
import 'schedule_screen.dart';
import '../models/message.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';

class ManagementScreen extends StatelessWidget {
  const ManagementScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  Widget build(BuildContext context) {
    // Mirrors the role groups in Laravel's routes/api.php.
    final access = RoleAccess(AppSession.of(context).user);
    final tabs = <Tab>[];
    final views = <Widget>[];
    if (access.canManageCategories) {
      tabs.add(const Tab(icon: Icon(Icons.category_outlined), text: 'Kategori'));
      views.add(_CategoryManager(api: api));
    }
    if (access.canManageSchedules) {
      tabs.add(const Tab(icon: Icon(Icons.schedule_outlined), text: 'Jadwal'));
      views.add(ScheduleManager(api: api));
    }
    if (access.canCreateBooking || access.canManageBookings) {
      tabs.add(const Tab(icon: Icon(Icons.event_available_outlined), text: 'Booking'));
      views.add(
        BookingManager(api: api, canCreate: access.canCreateBooking, canManage: access.canManageBookings),
      );
    }
    tabs.add(const Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Pesan'));
    views.add(_MessageManager(api: api));

    if (tabs.length == 1) {
      return views.first;
    }
    return DefaultTabController(
      length: tabs.length,
      child: Column(
        children: [
          TabBar(tabs: tabs),
          Expanded(child: TabBarView(children: views)),
        ],
      ),
    );
  }
}

class _CategoryManager extends StatefulWidget {
  const _CategoryManager({required this.api});

  final GlowinApi api;

  @override
  State<_CategoryManager> createState() => _CategoryManagerState();
}

class _CategoryManagerState extends State<_CategoryManager> {
  List<GlowinCategory> _categories = [];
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
      final categories = await widget.api.getCategories();
      if (mounted) {
        setState(() {
          _categories = categories;
          _isLoading = false;
        });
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

  Future<void> _editCategory([GlowinCategory? category]) async {
    final nameController = TextEditingController(text: category?.name ?? '');
    final descriptionController = TextEditingController(text: category?.description ?? '');
    try {
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(category == null ? 'Kategori baru' : 'Edit kategori'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Nama')),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Simpan')),
          ],
        ),
      );
      if (save != true) return;
      final name = nameController.text.trim();
      if (name.isEmpty) {
        _showMessage('Nama kategori wajib diisi.');
        return;
      }
      if (category == null) {
        await widget.api.createCategory(
          name: name,
          description: _nullableText(descriptionController.text),
        );
      } else {
        await widget.api.updateCategory(
          id: category.id,
          name: name,
          description: _nullableText(descriptionController.text),
        );
      }
      await _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } finally {
      nameController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _deleteCategory(GlowinCategory category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text('Kategori "${category.name}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.api.deleteCategory(category.id);
      await _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  String? _nullableText(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
          child: Row(
            children: [
              const Expanded(
                child: Text('Kategori hanya dapat dikelola oleh akun admin.', style: TextStyle(color: GlowColors.textSecondary, fontSize: 12)),
              ),
              IconButton(onPressed: _load, tooltip: 'Muat ulang', icon: const Icon(Icons.refresh)),
              IconButton.filledTonal(onPressed: () => _editCategory(), tooltip: 'Tambah kategori', icon: const Icon(Icons.add)),
            ],
          ),
        ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? GlowError(message: _error!, onRetry: _load)
                  : _categories.isEmpty
                      ? const GlowEmpty(message: 'Belum ada kategori.', icon: Icons.tag)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                          itemCount: _categories.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final category = _categories[index];
                            return GlowCard(
                              margin: EdgeInsets.zero,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              radius: 16,
                              child: Row(
                                children: [
                                  const Icon(Icons.tag, color: GlowColors.accent, size: 20),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(category.name, style: GlowText.authorName),
                                        if (category.description != null && category.description!.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 2),
                                            child: Text(category.description!, style: GlowText.muted.copyWith(fontSize: 13)),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Edit kategori',
                                    onPressed: () => _editCategory(category),
                                    icon: const Icon(Icons.edit_outlined, size: 20),
                                  ),
                                  IconButton(
                                    tooltip: 'Hapus kategori',
                                    onPressed: () => _deleteCategory(category),
                                    icon: const Icon(Icons.delete_outline, size: 20, color: GlowColors.danger),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

class _MessageManager extends StatefulWidget {
  const _MessageManager({required this.api});

  final GlowinApi api;

  @override
  State<_MessageManager> createState() => _MessageManagerState();
}

class _MessageManagerState extends State<_MessageManager> {
  final _userIdController = TextEditingController();
  final _messageController = TextEditingController();
  List<GlowinMessage> _messages = [];
  bool _isLoading = false;
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _userIdController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  int? get _userId => int.tryParse(_userIdController.text.trim());

  Future<void> _loadMessages() async {
    final userId = _userId;
    if (userId == null || userId < 1) {
      _showMessage('Masukkan ID pengguna untuk membuka percakapan.');
      return;
    }
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final messages = await widget.api.getMessages(userId: userId);
      if (mounted) {
        setState(() {
          _messages = messages;
          _isLoading = false;
        });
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

  Future<void> _sendMessage() async {
    final receiverId = _userId;
    final message = _messageController.text.trim();
    if (receiverId == null || receiverId < 1 || message.isEmpty) {
      _showMessage('Isi ID penerima dan pesan terlebih dahulu.');
      return;
    }
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await widget.api.createMessage(receiverId: receiverId, message: message);
      _messageController.clear();
      await _loadMessages();
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _editMessage(GlowinMessage message) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _MessageEditDialog(initial: message.message),
    );
    if (text == null) return;
    try {
      await widget.api.updateMessage(id: message.id, message: text);
      await _loadMessages();
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  Future<void> _deleteMessage(GlowinMessage message) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus pesan?'),
        content: Text('Pesan "${message.message}" akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.api.deleteMessage(message.id);
      await _loadMessages();
    } on ApiException catch (error) {
      _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _userIdController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'ID pengguna', prefixIcon: Icon(Icons.person_search_outlined)),
                  onSubmitted: (_) => _loadMessages(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(onPressed: _loadMessages, icon: const Icon(Icons.search)),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Align(alignment: Alignment.centerLeft, child: Text(_error!, style: const TextStyle(color: Colors.red))),
          ),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _messages.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Masukkan ID pengguna untuk melihat riwayat percakapan.'),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) => _MessageTile(
                        message: _messages[index],
                        onEdit: () => _editMessage(_messages[index]),
                        onDelete: () => _deleteMessage(_messages[index]),
                      ),
                    ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: const InputDecoration(hintText: 'Tulis pesan...', counterText: ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending ? null : _sendMessage,
                  icon: _isSending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ),
        ),
      ],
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

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.message, required this.onEdit, required this.onDelete});

  final GlowinMessage message;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        title: Text(message.message),
        subtitle: Text('Dari ${message.senderId} • Pesan #${message.id}'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Hapus')),
          ],
        ),
      ),
    );
  }
}