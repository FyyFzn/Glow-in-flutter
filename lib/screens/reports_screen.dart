import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/glow_ui.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  List<Map<String, dynamic>> _items = [];
  String _status = 'all';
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
      final items = await widget.api.getReports(status: _status);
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

  Future<void> _updateStatus(Map<String, dynamic> item, String status) async {
    final id = int.tryParse('${item['id']}');
    if (id == null) return;
    try {
      await widget.api.updateReportStatus(id, status);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(int id) async {
    try {
      await widget.api.deleteReport(id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _deleteContent(int id) async {
    try {
      await widget.api.deleteReportedContent(id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              initialValue: _status,
              decoration: const InputDecoration(labelText: 'Filter status'),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('Semua')),
                DropdownMenuItem(value: 'menunggu', child: Text('Menunggu')),
                DropdownMenuItem(value: 'diproses', child: Text('Diproses')),
                DropdownMenuItem(value: 'selesai', child: Text('Selesai')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _status = value);
                _load();
              },
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? GlowError(message: _error!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final item = _items[index];
                            final id = int.tryParse('${item['id']}') ?? 0;
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              child: ListTile(
                                title: Text('${item['reported_type']} #${item['reported_id']}'),
                                subtitle: Text('${item['reported_content'] ?? ''}\nStatus: ${item['status']}'),
                                isThreeLine: true,
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'diproses' || value == 'selesai' || value == 'menunggu') {
                                      _updateStatus(item, value);
                                    } else if (value == 'hapus') {
                                      _delete(id);
                                    } else if (value == 'hapus_konten') {
                                      _deleteContent(id);
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem(value: 'menunggu', child: Text('Menunggu')),
                                    PopupMenuItem(value: 'diproses', child: Text('Diproses')),
                                    PopupMenuItem(value: 'selesai', child: Text('Selesai')),
                                    PopupMenuItem(value: 'hapus_konten', child: Text('Hapus konten')),
                                    PopupMenuItem(value: 'hapus', child: Text('Hapus laporan')),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
