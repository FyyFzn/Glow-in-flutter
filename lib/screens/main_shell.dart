import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/glowin_api.dart';
import '../theme/glow_theme.dart';
import '../widgets/app_session.dart';
import '../widgets/glow_ui.dart';
import 'booking_screen.dart';
import 'chat_screen.dart';
import 'explore_screen.dart';
import 'feed_screen.dart';
import 'management_screen.dart';
import 'notifications_screen.dart';
import 'post_form_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';
import 'spesialis_dashboard_screen.dart';
import 'admin_dashboard_screen.dart';
import 'reports_screen.dart';
import 'leaderboard_screen.dart';
import 'specialists_screen.dart';

/// Kerangka utama aplikasi. Meniru sidebar kiri Laravel
/// (`partials/sidebar.blade.php`): logo, daftar menu sesuai role, tombol
/// **Post** untuk postinger, dan kartu user di bawah.
class MainShell extends StatefulWidget {
  const MainShell({
    required this.api,
    required this.onLogout,
    this.user,
    this.onUserChanged,
    super.key,
  });

  final GlowinApi api;
  final Future<void> Function() onLogout;

  /// Signed-in account, or null when its profile has not been loaded yet.
  final GlowinUser? user;
  final void Function(GlowinUser user)? onUserChanged;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  String _selected = 'home';
  int? _unreadNotifications;

  @override
  void initState() {
    super.initState();
    if (widget.user == null) _loadProfile();
    _loadUnreadCount();
  }

  /// The token was kept although the profile could not be loaded at startup
  /// (e.g. no connection). Try again so role-specific navigation appears.
  Future<void> _loadProfile() async {
    try {
      final user = await widget.api.getProfile();
      widget.onUserChanged?.call(user);
    } on ApiException {
      // Screens show the error and offer a retry.
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await widget.api.getUnreadNotificationCount();
      if (mounted) setState(() => _unreadNotifications = count);
    } on ApiException {
      // The badge is optional; leave the previous value.
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => NotificationsScreen(api: widget.api)),
    );
    await _loadUnreadCount();
  }

  Future<void> _createPost() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PostFormScreen(api: widget.api)),
    );
  }

  /// Urutan dan label menu mengikuti `partials/sidebar.blade.php` per role.
  /// Halaman yang hanya punya route web di Laravel (Dashboard spesialis,
  /// Dashboard/Reports admin, Leaderboard) tidak ditampilkan karena tidak ada
  /// endpoint API untuk datanya.
  List<_NavItem> _itemsFor(RoleAccess access) {
    final isSpesialis = access.user?.isSpesialis ?? false;
    final isAdmin = access.user?.isAdmin ?? false;
    final notifications = _NavItem(
      icon: Icons.notifications_outlined,
      label: 'Notifications',
      onTap: _openNotifications,
    );
    // Sidebar spesialis menamai menu ini "Chat"; postinger "Messages".
    final messages = _NavItem(
      icon: Icons.chat_bubble_outline,
      label: isSpesialis ? 'Chat' : 'Messages',
      page: ChatScreen(api: widget.api),
    );
    final profile = _NavItem(
      icon: Icons.person_outline,
      label: 'Profile',
      page: ProfileScreen(
        api: widget.api,
        onLogout: widget.onLogout,
        user: widget.user,
        onUserChanged: widget.onUserChanged,
      ),
    );

    if (isSpesialis) {
      return [
        _NavItem(icon: Icons.dashboard_outlined, label: 'Dashboard', page: SpesialisDashboardScreen(api: widget.api)),
        _NavItem(icon: Icons.calendar_month_outlined, label: 'Schedule', page: ScheduleManager(api: widget.api)),
        _NavItem(
          icon: Icons.event_available_outlined,
          label: 'Bookings',
          page: BookingManager(api: widget.api, canCreate: false, canManage: access.canManageBookings),
        ),
        messages,
        notifications,
        profile,
      ];
    }

    if (isAdmin) {
      return [
        _NavItem(icon: Icons.dashboard_outlined, label: 'Dashboard', page: AdminDashboardScreen(api: widget.api)),
        _NavItem(icon: Icons.report_outlined, label: 'Reports', page: ReportsScreen(api: widget.api)),
        _NavItem(icon: Icons.dashboard_outlined, label: 'Kelola', page: ManagementScreen(api: widget.api)),
        messages,
        notifications,
        profile,
      ];
    }

    // Postinger: Home, Explore, Notifications, Messages, Leaderboard,
    // My Bookings, Specialists, Profile + tombol Post.
    return [
      _NavItem(icon: Icons.home_outlined, label: 'Home', page: FeedScreen(api: widget.api)),
      _NavItem(icon: Icons.search_outlined, label: 'Explore', page: ExploreScreen(api: widget.api)),
      _NavItem(icon: Icons.leaderboard_outlined, label: 'Leaderboard', page: LeaderboardScreen(api: widget.api, currentUserId: widget.user?.id)),
      _NavItem(icon: Icons.people_outline, label: 'Spesialis', page: SpecialistsScreen(api: widget.api, currentUserId: widget.user?.id)),
      notifications,
      messages,
      profile,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final session = AppSession.of(context);
    final access = RoleAccess(session.user);
    final items = _itemsFor(access);
    final pages = items.where((item) => item.page != null).toList();
    if (pages.isNotEmpty && !pages.any((item) => item.label.toLowerCase() == _selected)) {
      _selected = pages.first.label.toLowerCase();
    }
    final currentIndex = pages.indexWhere((item) => item.label.toLowerCase() == _selected).clamp(0, pages.length - 1);
    final unread = _unreadNotifications ?? 0;
    final user = widget.user ?? session.user;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        leading: isMobile ? null : Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            tooltip: 'Menu',
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.chat_bubble_rounded, color: GlowColors.accentDeep, size: 22),
            const SizedBox(width: 8),
            Text(_titleFor(access), style: GlowText.pageTitle),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _openNotifications,
            tooltip: 'Notifikasi',
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: GlowColors.accentDeep,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none),
            ),
          ),
        ],
      ),
      drawer: isMobile ? null : Drawer(
        backgroundColor: GlowColors.card,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_rounded, color: GlowColors.accentDeep, size: 26),
                    const SizedBox(width: 12),
                    Text(access.user?.isSpesialis ?? false ? 'Glow-in Specialist' : (access.user?.isAdmin ?? false ? 'Glow-in Admin' : 'Glow-in'), style: GlowText.logo.copyWith(fontSize: 20)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    for (final item in items)
                      _SidebarItem(
                        icon: item.icon,
                        label: item.label,
                        active: item.page != null && item.label.toLowerCase() == _selected,
                        badge: item.label == 'Notifications' ? unread : 0,
                        onTap: () {
                          Navigator.pop(context);
                          if (item.page != null) {
                            setState(() => _selected = item.label.toLowerCase());
                          } else {
                            item.onTap?.call();
                          }
                        },
                      ),
                  ],
                ),
              ),
              if (access.canCreatePost)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: FilledButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _createPost();
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.button)),
                    ),
                    child: const Text('Post'),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FA),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      GlowAvatar(name: user?.name ?? 'User', picture: user?.profilePic, size: 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              (user?.name.isNotEmpty ?? false) ? user!.name : (user?.username ?? 'User'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: GlowText.fontFamily,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: GlowColors.textPrimary,
                              ),
                            ),
                            Text('@${user?.username ?? 'user'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: GlowText.small),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Logout',
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onLogout();
                        },
                        icon: const Icon(Icons.logout, size: 20, color: GlowColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(index: currentIndex, children: pages.map((item) => item.page!).toList()),
      bottomNavigationBar: isMobile
          ? BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: (index) => setState(() => _selected = pages[index].label.toLowerCase()),
              type: BottomNavigationBarType.fixed,
              items: [
                for (final item in pages)
                  BottomNavigationBarItem(icon: Icon(item.icon), label: item.label),
              ],
            )
          : null,
      floatingActionButton: isMobile && access.canCreatePost
          ? FloatingActionButton(
              onPressed: _createPost,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  String _titleFor(RoleAccess access) {
    if (access.user?.isSpesialis ?? false) return 'Glow-in Specialist';
    if (access.user?.isAdmin ?? false) return 'Glow-in Admin';
    return 'Glow-in';
  }
}

class _NavItem {
  const _NavItem({required this.icon, required this.label, this.page, this.onTap});

  final IconData icon;
  final String label;
  final Widget? page;
  final VoidCallback? onTap;
}

/// Item sidebar: `.nav-item` di `growincss.css` (gap 18, radius 12, aktif
/// memakai latar `#F4F7FE`).
class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: active ? GlowColors.navActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(GlowRadii.button),
        child: InkWell(
          borderRadius: BorderRadius.circular(GlowRadii.button),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(icon, size: 22, color: active ? GlowColors.textPrimary : GlowColors.navInactive),
                    if (badge > 0)
                      Positioned(
                        right: -8,
                        top: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: GlowColors.accentDeep,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            style: const TextStyle(
                              fontFamily: GlowText.fontFamily,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 18),
                Text(
                  label,
                  style: GlowText.navItem.copyWith(color: active ? GlowColors.textPrimary : GlowColors.navInactive),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
