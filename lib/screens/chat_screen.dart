import 'package:flutter/material.dart';

import '../models/message.dart';
import '../services/glowin_api.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({required this.api, super.key});

  final GlowinApi api;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late Future<List<Map<String, dynamic>>> _users = widget.api.getChatUsers();
  int? _currentUserId;

  Future<void> _openConversation(Map<String, dynamic> user) async {
    final id = int.tryParse('${user['id']}');
    if (id == null) return;
    final name = user['name']?.toString() ?? user['username']?.toString() ?? 'Pengguna';
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _ConversationScreen(api: widget.api, userId: id, name: name, currentUserId: _currentUserId),
    ));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
        future: _users,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Gagal memuat kontak: ${snapshot.error}'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final users = snapshot.data!;
          if (users.isEmpty) return const Center(child: Text('Belum ada kontak.'));
          return RefreshIndicator(
            onRefresh: () async { setState(() => _users = widget.api.getChatUsers()); await _users; },
            child: ListView(
              children: [for (final user in users) ListTile(
                leading: CircleAvatar(child: Text((user['name']?.toString() ?? '?').characters.first.toUpperCase())),
                title: Text(user['name']?.toString() ?? 'Pengguna'),
                subtitle: Text(user['username']?.toString() ?? ''),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openConversation(user),
              )],
            ),
          );
        },
      );
}

class _ConversationScreen extends StatefulWidget {
  const _ConversationScreen({required this.api, required this.userId, required this.name, required this.currentUserId});
  final GlowinApi api;
  final int userId;
  final String name;
  final int? currentUserId;

  @override
  State<_ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<_ConversationScreen> {
  final _controller = TextEditingController();
  late Future<List<GlowinMessage>> _messages = widget.api.getMessages(userId: widget.userId);
  bool _sending = false;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await widget.api.createMessage(receiverId: widget.userId, message: text);
      _controller.clear();
      setState(() => _messages = widget.api.getMessages(userId: widget.userId));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Pesan gagal dikirim: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: Column(children: [
          Expanded(child: FutureBuilder<List<GlowinMessage>>(
            future: _messages,
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text('Gagal memuat pesan: ${snapshot.error}'));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              if (snapshot.data!.isEmpty) return const Center(child: Text('Mulai percakapan.'));
              return ListView(padding: const EdgeInsets.all(12), children: [
                for (final message in snapshot.data!) Align(
                  alignment: message.receiverId == widget.userId ? Alignment.centerRight : Alignment.centerLeft,
                  child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(message.message))),
                ),
              ]);
            },
          )),
          SafeArea(child: Padding(padding: const EdgeInsets.all(8), child: Row(children: [
            Expanded(child: TextField(controller: _controller, maxLength: 1000, decoration: const InputDecoration(hintText: 'Tulis pesan', counterText: ''))),
            IconButton(onPressed: _sending ? null : _send, icon: const Icon(Icons.send)),
          ]))),
        ]),
      );
}
