import 'package:flutter/material.dart';

import '../config/app_config.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.onLogout, super.key});

  final Future<void> Function() onLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari Glowin?'),
        content: const Text('Token sesi akan dihapus dari perangkat ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Keluar')),
        ],
      ),
    );
    if (confirm == true) await onLogout();
  }

  @override
  Widget build(BuildContext context) {
    final host = Uri.tryParse(AppConfig.apiBaseUrl)?.host;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('Akun & pengaturan', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFEFE8E2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Color(0xFFFFEFE3),
                      child: Icon(Icons.wb_sunny_rounded, color: Color(0xFFFF6B00)),
                    ),
                    SizedBox(width: 12),
                    Text('Glowin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Server API', style: TextStyle(color: Color(0xFF766E68), fontSize: 12)),
                const SizedBox(height: 4),
                SelectableText(
                  host == null || host.isEmpty ? 'Belum dikonfigurasi' : host,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text('Modul aplikasi', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        const _ModuleTile(icon: Icons.dynamic_feed_outlined, title: 'Postingan', subtitle: 'GET, POST, PUT, DELETE'),
        const _ModuleTile(icon: Icons.category_outlined, title: 'Kategori', subtitle: 'GET, POST, PUT, DELETE · role admin'),
        const _ModuleTile(icon: Icons.chat_bubble_outline, title: 'Pesan', subtitle: 'GET, POST, PUT, DELETE · perlu ID pengguna'),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: () => _confirmLogout(context),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
        ),
        const SizedBox(height: 12),
        const Text(
          'Glowin · aplikasi Flutter berbasis API Laravel',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF9A8D83), fontSize: 12),
        ),
      ],
    );
  }
}

class _ModuleTile extends StatelessWidget {
  const _ModuleTile({required this.icon, required this.title, required this.subtitle});

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFFF6B00)),
        title: Text(title),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}