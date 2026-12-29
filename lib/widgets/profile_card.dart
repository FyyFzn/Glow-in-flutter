import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/glow_theme.dart';
import 'glow_ui.dart';

/// Kartu profil. Padanan `profile/show.blade.php` + `profile.css`
/// (`.profile-card`, `.profile-cover`, `.avatar-large`, `.profile-name`,
/// `.profile-bio`, `.profile-meta`, `.profile-stats`).
class ProfileCard extends StatelessWidget {
  const ProfileCard({
    required this.name,
    required this.username,
    required this.picture,
    this.headerPic,
    this.bio,
    this.location,
    this.joined,
    this.postsCount,
    this.followersCount = 0,
    this.followingCount = 0,
    this.actions,
    this.onFollowers,
    this.onFollowing,
    super.key,
  });

  final String name;
  final String username;
  final String? picture;
  final String? headerPic;
  final String? bio;
  final String? location;

  /// Teks `Joined <bulan tahun>`.
  final String? joined;

  /// Null berarti statistik postingan tidak ditampilkan (halaman publik hanya
  /// menampilkan Following/Followers seperti di Laravel).
  final int? postsCount;
  final int followersCount;
  final int followingCount;
  final Widget? actions;
  final VoidCallback? onFollowers;
  final VoidCallback? onFollowing;

  @override
  Widget build(BuildContext context) {
    final coverUrl = AppConfig.resolveUrl(headerPic) ??
        'https://images.unsplash.com/photo-1505839673365-e3971f8d9184?auto=format&fit=crop&w=1400&q=80';

    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(GlowRadii.profile),
        border: Border.all(color: GlowColors.cardBorder),
        boxShadow: const [BoxShadow(color: Color(0x05000000), blurRadius: 10, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 220,
            width: double.infinity,
            child: Image.network(
              coverUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: const Color(0xFFE2E8F0)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 4),
                        ),
                        child: GlowAvatar(name: name, picture: picture, size: 84),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name.isEmpty ? username : name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: GlowText.fontFamily,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        height: 1,
                                        color: GlowColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.verified, color: Color(0xFF2FBF71), size: 18),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text('@$username', style: GlowText.handle),
                            ],
                          ),
                        ),
                      ),
                      ?actions,
                    ],
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (bio == null || bio!.trim().isEmpty) ? 'No bio available.' : bio!,
                        style: GlowText.muted.copyWith(height: 1.6),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        children: [
                          ?_metaRow(
                            Icons.calendar_today_outlined,
                            joined == null ? null : 'Joined $joined',
                          ),
                          ?_metaRow(
                            Icons.location_on_outlined,
                            (location == null || location!.trim().isEmpty) ? 'Unknown location' : location,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (postsCount != null) ...[
                            _Stat(label: 'Postingan', value: '$postsCount'),
                            const SizedBox(width: 20),
                          ],
                          _Stat(label: 'Following', value: '$followingCount', onTap: onFollowing),
                          const SizedBox(width: 20),
                          _Stat(label: 'Followers', value: '$followersCount', onTap: onFollowers),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `.profile-meta`: ikon + teks.
Widget? _metaRow(IconData icon, String? text) {
  if (text == null) return null;
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 14, color: GlowColors.textTertiary),
      const SizedBox(width: 6),
      Text(text, style: GlowText.small.copyWith(fontSize: 14)),
    ],
  );
}

/// `.profile-stats .mutual-tab`: angka lalu label.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: GlowText.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: GlowColors.textPrimary,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontFamily: GlowText.fontFamily, fontSize: 14, color: GlowColors.textSecondary)),
      ],
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(6), child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: content));
  }
}
