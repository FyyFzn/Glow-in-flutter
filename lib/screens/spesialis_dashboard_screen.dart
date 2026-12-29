import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/glow_ui.dart';

class SpesialisDashboardScreen extends StatefulWidget {
  const SpesialisDashboardScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<SpesialisDashboardScreen> createState() => _SpesialisDashboardScreenState();
}

class _SpesialisDashboardScreenState extends State<SpesialisDashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _recent = [];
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
      final data = await widget.api.getSpesialisDashboard();
      if (!mounted) return;
      setState(() {
        _stats = (data['stats'] as Map?)?.cast<String, dynamic>() ?? {};
        _recent = (data['recent_bookings'] as List?)?.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Spesialis')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _stat('Jadwal', _stats['total_schedules']),
                          _stat('Booking', _stats['total_bookings']),
                          _stat('Menunggu', _stats['pending_requests']),
                          _stat('Terkonfirmasi', _stats['confirmed']),
                          _stat('Selesai', _stats['completed']),
                          _stat('Hari ini', _stats['today_bookings']),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('Booking terbaru', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (_recent.isEmpty) const Text('Belum ada booking.'),
                      for (final item in _recent)
                        ListTile(
                          title: Text('Booking #${item['id']}'),
                          subtitle: Text('Status: ${item['status']}'),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _stat(String label, Object? value) {
    return SizedBox(
      width: 100,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
