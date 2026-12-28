import 'package:flutter/material.dart';

import '../services/glowin_api.dart';
import 'explore_screen.dart';
import 'feed_screen.dart';
import 'management_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({required this.api, required this.onLogout, super.key});

  final GlowinApi api;
  final Future<void> Function() onLogout;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final titles = ['Glowin', 'Explore', 'Chat', 'Manajemen', 'Akun'];
    final pages = [
      FeedScreen(api: widget.api),
      ExploreScreen(api: widget.api),
      ChatScreen(api: widget.api),
      ManagementScreen(api: widget.api),
      ProfileScreen(onLogout: widget.onLogout),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Icon(Icons.wb_sunny_rounded, color: Color(0xFFFF6B00), size: 23),
            const SizedBox(width: 8),
            Text(titles[_selectedIndex], style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Explore'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Chat'),
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Kelola'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}