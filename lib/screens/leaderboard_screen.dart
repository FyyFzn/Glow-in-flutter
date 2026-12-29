import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../widgets/glow_ui.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({required this.api, this.currentUserId, super.key});

  final GlowinApi api;
  final int? currentUserId;

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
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
      final items = await widget.api.getLeaderboard();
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

  @override
  Widget build(BuildContext context) {
    final currentId = widget.currentUserId;
    Map<String, dynamic>? me;
    int myRank = 0;
    int myPoints = 0;
    for (var i = 0; i < _items.length; i++) {
      final item = _items[i];
      final id = int.tryParse('${item['id']}');
      if (currentId != null && id == currentId) {
        me = item;
        myRank = i + 1;
        myPoints = int.tryParse('${item['points']}') ?? 0;
        break;
      }
    }
    final displayName = me == null ? 'Kamu' : _name(me);

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? GlowError(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('#${myRank == 0 ? '-' : myRank}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                                    const Text('Your Rank', style: TextStyle(color: Colors.grey)),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        CircleAvatar(backgroundImage: NetworkImage(_avatar(me ?? {}))),
                                        const SizedBox(width: 8),
                                        Flexible(child: Text(displayName, overflow: TextOverflow.ellipsis)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Text('$myPoints points', style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: const [
                          Expanded(flex: 1, child: Text('Rank', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(flex: 4, child: Text('User', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(flex: 2, child: Text('Points', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                      const Divider(),
                      if (_items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: Text('Belum ada data pengguna')),
                        ),
                      for (var i = 0; i < _items.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(flex: 1, child: Text('${i + 1}')),
                              Expanded(
                                flex: 4,
                                child: Row(
                                  children: [
                                    CircleAvatar(radius: 14, backgroundImage: NetworkImage(_avatar(_items[i]))),
                                    const SizedBox(width: 8),
                                    Flexible(child: Text(_name(_items[i]), overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text('${_items[i]['points'] ?? 0}', textAlign: TextAlign.right),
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

