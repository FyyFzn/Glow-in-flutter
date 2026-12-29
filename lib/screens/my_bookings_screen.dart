import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/glow_ui.dart';

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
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

  Future<void> _cancel(int id) async {
    try {
      await widget.api.updateBooking(id: id, status: 'canceled');
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _delete(int id) async {
    try {
      await widget.api.deleteBooking(id);
      await _load();
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: _isLoading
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
                          title: Text('Booking #$id'),
                          subtitle: Text('Status: ${item['status']}'),
                          trailing: Wrap(
                            children: [
                              TextButton(onPressed: () => _cancel(id), child: const Text('Batal')),
                              TextButton(onPressed: () => _delete(id), child: const Text('Hapus')),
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
