import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/glow_ui.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Map<String, dynamic> _stats = {};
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
      final data = await widget.api.getAdminDashboard();
      if (!mounted) return;
      setState(() {
        _stats = (data['stats'] as Map?)?.cast<String, dynamic>() ?? {};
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
      appBar: AppBar(title: const Text('Dashboard Admin')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _stat('Total users', _stats['total_users']),
                      _stat('Postinger', _stats['total_postingers']),
                      _stat('Spesialis', _stats['total_spesialis']),
                      _stat('Total post', _stats['total_posts']),
                      _stat('Laporan menunggu', _stats['pending_reports']),
                    ],
                  ),
                ),
    );
  }

  Widget _stat(String label, Object? value) {
    return Card(
      child: ListTile(
        title: Text(label),
        trailing: Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
