import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import 'chat_screen.dart';
import 'user_profile_screen.dart';

class SpecialistsScreen extends StatefulWidget {
  const SpecialistsScreen({required this.api, this.currentUserId, super.key});

  final GlowinApi api;
  final int? currentUserId;

  @override
  State<SpecialistsScreen> createState() => _SpecialistsScreenState();
}

class _SpecialistsScreenState extends State<SpecialistsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  List<Map<String, dynamic>> _specialists = [];
  List<Map<String, dynamic>> _schedules = [];
  List<Map<String, dynamic>> _bookings = [];
  bool _isLoading = true;
  String? _error;
  bool _isBooking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final specialistData = await widget.api.getMobileSpecialists();
      final bookings = await widget.api.getMobileBookings();
      if (!mounted) return;
      setState(() {
        _specialists = (specialistData['specialists'] as List?)?.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
        final now = DateTime.now();
        _schedules = ((specialistData['schedules'] as List?)?.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [])
            .where((item) {
              final status = item['status']?.toString();
              if (status != 'available') return false;
              final date = item['available_date']?.toString();
              final start = item['start_time']?.toString();
              if (date == null || start == null) return false;
              final scheduled = DateTime.tryParse('$date $start:00') ?? DateTime.tryParse('$date $start');
              if (scheduled == null) return false;
              return scheduled.isAfter(now);
            }).toList();
        _bookings = bookings;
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

  Future<void> _book(Map<String, dynamic> schedule) async {
    final id = int.tryParse('${schedule['id']}');
    if (id == null) return;
    final notesController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Book Sesi'),
        content: TextField(
          controller: notesController,
          maxLines: 3,
          maxLength: 5000,
          decoration: const InputDecoration(labelText: 'Catatan untuk spesialis (opsional)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Book Sesi')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isBooking = true);
    try {
      await widget.api.createBooking(scheduleId: id, notes: notesController.text.trim().isEmpty ? null : notesController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Booking dikirim. Menunggu respons spesialis.')));
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isBooking = false);
    }
  }

  Future<void> _openChat(Map<String, dynamic> booking) async {
    final schedule = booking['schedule'] is Map ? Map<String, dynamic>.from(booking['schedule']) : <String, dynamic>{};
    final specialist = schedule['spesialis'] is Map ? Map<String, dynamic>.from(schedule['spesialis']) : <String, dynamic>{};
    final id = int.tryParse('${specialist['id'] ?? schedule['spesialis_id']}');
    if (id == null) return;
    final name = _name(specialist);
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => ConversationScreen(api: widget.api, userId: id, name: name, currentUserId: widget.currentUserId ?? AppSession.of(context).user?.id)),
    );
  }

  Future<void> _payBooking(Map<String, dynamic> booking) async {
    final id = int.tryParse('${booking['id']}');
    if (id == null) return;
    try {
      await widget.api.updateBooking(id: id, status: 'confirmed');
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pembayaran berhasil. Booking terkonfirmasi.')));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _cancelBooking(Map<String, dynamic> booking) async {
    final id = int.tryParse('${booking['id']}');
    if (id == null) return;
    try {
      await widget.api.updateBooking(id: id, status: 'canceled');
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spesialis'),
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Find Specialist'), Tab(text: 'My Bookings')]),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : TabBarView(
                  controller: _tabs,
                  children: [
                    RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          const Text('List of Specialists', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          if (_specialists.isEmpty) const Text('Belum ada spesialis.'),
                          for (final sp in _specialists)
                            ListTile(
                              leading: CircleAvatar(backgroundImage: NetworkImage(_avatar(sp))),
                              title: Text(_name(sp)),
                              subtitle: Text('@${sp['username'] ?? ''}${sp['specialty'] != null ? ' · ${sp['specialty']['name'] ?? sp['specialty']}' : ''}'),
                              trailing: TextButton(
                                onPressed: () {
                                  final username = sp['username']?.toString();
                                  if (username != null && username.isNotEmpty) {
                                    Navigator.push<void>(context, MaterialPageRoute(builder: (_) => UserProfileScreen(api: widget.api, username: username)));
                                  }
                                },
                                child: const Text('Lihat Profil'),
                              ),
                            ),
                          const SizedBox(height: 16),
                          const Text('Available Schedule', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          if (_schedules.isEmpty) const Text('Belum ada jadwal tersedia.'),
                          for (final s in _schedules)
                            Card(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(radius: 16, backgroundImage: NetworkImage(_avatar(s['spesialis'] is Map ? Map<String, dynamic>.from(s['spesialis']) : s))),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(_name(s['spesialis'] is Map ? Map<String, dynamic>.from(s['spesialis']) : s)),
                                              Text('@${(s['spesialis'] is Map ? (s['spesialis']['username'] ?? '') : '')}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                            ],
                                          ),
                                        ),
                                        Text(_currency(s['price_amount']), style: const TextStyle(fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text('${s['available_date']} · ${s['start_time']} - ${s['end_time']}'),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: FilledButton(
                                        onPressed: _isBooking ? null : () => _book(s),
                                        child: const Text('Book Sesi'),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    RefreshIndicator(
                      onRefresh: _load,
                      child: _bookings.isEmpty
                          ? ListView(children: const [SizedBox(height: 120), Center(child: Text('Belum ada booking.'))])
                          : ListView.builder(
                              itemCount: _bookings.length,
                              itemBuilder: (context, index) {
                                final b = _bookings[index];
                                final status = b['status']?.toString() ?? '';
                                final schedule = b['schedule'] is Map ? Map<String, dynamic>.from(b['schedule']) : <String, dynamic>{};
                                final specialist = schedule['spesialis'] is Map ? Map<String, dynamic>.from(schedule['spesialis']) : <String, dynamic>{};
                                final canChat = status == 'confirmed' || status == 'completed';
                                return Card(
                                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(radius: 16, backgroundImage: NetworkImage(_avatar(specialist))),
                                            const SizedBox(width: 8),
                                            Expanded(child: Text(_name(specialist), style: const TextStyle(fontWeight: FontWeight.bold))),
                                            Text(status, style: const TextStyle(color: Colors.grey)),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text('${schedule['available_date']} · ${schedule['start_time']} - ${schedule['end_time']}'),
                                        Text('Harga: ${_currency(b['price_amount'])} · Fee: ${_currency(b['platform_fee_amount'])} · Total: ${_currency(b['total_amount'])}'),
                                        if (b['notes'] != null && b['notes'].toString().isNotEmpty) Text('Catatan: ${b['notes']}'),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            if (status == 'pending_payment')
                                              FilledButton(onPressed: () => _payBooking(b), child: const Text('Bayar sekarang (simulasi)')),
                                            if (canChat)
                                              OutlinedButton(onPressed: () => _openChat(b), child: const Text('Chat dengan spesialis')),
                                            if (status == 'pending_specialist' || status == 'pending_payment')
                                              TextButton(onPressed: () => _cancelBooking(b), child: const Text('Batalkan')),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

