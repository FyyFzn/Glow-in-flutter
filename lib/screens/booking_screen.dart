import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import 'chat_screen.dart';

class BookingManager extends StatefulWidget {
  const BookingManager({required this.api, this.canCreate = false, this.canManage = false, super.key});

  final GlowinApi api;
  final bool canCreate;
  final bool canManage;

  @override
  State<BookingManager> createState() => _BookingManagerState();
}

class _BookingManagerState extends State<BookingManager> {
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
      final items = await widget.api.getMobileBookings();
      if (!mounted) return;
      setState(() {
        _items = items;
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

  String _name(Map<String, dynamic> item) {
    final name = item['name']?.toString().trim();
    if (name != null && name.isNotEmpty) return name;
    return item['username']?.toString() ?? 'Pengguna';
  }

  String _avatar(Map<String, dynamic> item) {
    final pic = item['profile_pic']?.toString();
    if (pic != null && pic.isNotEmpty) return pic;
    return 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(_name(item))}&background=ff6b00&color=ffffff';
  }

  String _currency(Object? value) {
    final number = int.tryParse('$value') ?? 0;
    return 'Rp ${number.toString().replaceAllMapped(RegExp(r'(\\d{1,3})(?=(\\d{3})+(?!\\d))'), (match) => '${match[1]}.')}';
  }

  Future<void> _updateStatus(Map<String, dynamic> booking, String status) async {
    final id = int.tryParse('${booking['id']}');
    if (id == null) return;
    try {
      await widget.api.updateBooking(id: id, status: status);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(Map<String, dynamic> booking) async {
    final id = int.tryParse('${booking['id']}');
    if (id == null) return;
    try {
      await widget.api.deleteBooking(id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openChat(Map<String, dynamic> booking) {
    final postinger = booking['postinger'] is Map ? Map<String, dynamic>.from(booking['postinger']) : <String, dynamic>{};
    final schedule = booking['schedule'] is Map ? Map<String, dynamic>.from(booking['schedule']) : <String, dynamic>{};
    final specialist = schedule['spesialis'] is Map ? Map<String, dynamic>.from(schedule['spesialis']) : <String, dynamic>{};
    final currentUserId = AppSession.of(context).user?.id;
    int? targetId;
    String targetName = 'Pengguna';
    if (widget.canManage) {
      targetId = int.tryParse('${postinger['id'] ?? booking['postinger_id']}');
      targetName = _name(postinger);
    } else {
      targetId = int.tryParse('${specialist['id'] ?? schedule['spesialis_id']}');
      targetName = _name(specialist);
    }
    if (targetId == null) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ConversationScreen(api: widget.api, userId: targetId!, name: targetName, currentUserId: currentUserId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.canManage ? 'Bookings' : 'My Bookings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _items.isEmpty
                      ? ListView(children: const [SizedBox(height: 120), Center(child: Text('Belum ada booking.'))])
                      : ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final b = _items[index];
                            final status = b['status']?.toString() ?? '';
                            final schedule = b['schedule'] is Map ? Map<String, dynamic>.from(b['schedule']) : <String, dynamic>{};
                            final postinger = b['postinger'] is Map ? Map<String, dynamic>.from(b['postinger']) : <String, dynamic>{};
                            final specialist = schedule['spesialis'] is Map ? Map<String, dynamic>.from(schedule['spesialis']) : <String, dynamic>{};
                            final canChat = status == 'confirmed' || status == 'completed';
                            final person = widget.canManage ? postinger : specialist;
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(radius: 16, backgroundImage: NetworkImage(_avatar(person))),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text(_name(person), style: const TextStyle(fontWeight: FontWeight.bold))),
                                        Text(status, style: const TextStyle(color: Colors.grey)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text('${schedule['available_date']} · ${schedule['start_time']} - ${schedule['end_time']}'),
                                    Text('Total: ${_currency(b['total_amount'])}'),
                                    if (b['notes'] != null && b['notes'].toString().isNotEmpty) Text('Catatan: ${b['notes']}'),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      children: [
                                        if (widget.canManage && status == 'pending_specialist') ...[
                                          FilledButton(onPressed: () => _updateStatus(b, 'confirmed'), child: const Text('Terima')),
                                          OutlinedButton(onPressed: () => _updateStatus(b, 'canceled'), child: const Text('Tolak')),
                                        ],
                                        if (widget.canManage && status == 'confirmed')
                                          FilledButton(onPressed: () => _updateStatus(b, 'completed'), child: const Text('Selesai')),
                                        if (!widget.canManage && status == 'pending_payment')
                                          FilledButton(onPressed: () => _updateStatus(b, 'confirmed'), child: const Text('Bayar sekarang (simulasi)')),
                                        if (canChat)
                                          OutlinedButton(onPressed: () => _openChat(b), child: const Text('Chat')),
                                        if (!widget.canManage && (status == 'pending_specialist' || status == 'pending_payment'))
                                          TextButton(onPressed: () => _updateStatus(b, 'canceled'), child: const Text('Batalkan')),
                                        if (widget.canManage)
                                          TextButton(onPressed: () => _delete(b), child: const Text('Hapus')),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}

