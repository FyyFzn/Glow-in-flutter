import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/glow_theme.dart';

/// Avatar dengan fallback inisial oranye, meniru `ui-avatars.com` yang dipakai
/// Laravel (`?background=ff6b00&color=ffffff`) sehingga tetap tampil saat offline.
class GlowAvatar extends StatelessWidget {
  const GlowAvatar({required this.name, this.picture, this.size = 44, super.key});

  final String name;
  final String? picture;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = AppConfig.resolveUrl(picture);
    final initial = name.trim().isEmpty ? 'G' : name.trim().characters.first.toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: GlowColors.accent,
      child: Text(
        initial,
        style: TextStyle(
          fontFamily: GlowText.fontFamily,
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
        ),
      ),
    );

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url == null
            ? fallback
            : Image.network(
                url,
                fit: BoxFit.cover,
                width: size,
                height: size,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

/// Kartu postingan: `.tweet-card` di `growincss.css`
/// (radius 24, padding 24, shadow `0 4px 25px rgba(0,0,0,.04)`).
class GlowCard extends StatelessWidget {
  const GlowCard({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.radius = GlowRadii.card,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: GlowColors.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x08000000)),
        boxShadow: const [
          BoxShadow(color: Color(0x0A000000), blurRadius: 25, offset: Offset(0, 4)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}

/// Pill kategori: `.post-category-tag` di `glowin-extra.css`.
class GlowTag extends StatelessWidget {
  const GlowTag(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4EC),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontFamily: GlowText.fontFamily,
          color: GlowColors.accent,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

/// Tombol follow: `.follow-pill-btn` di `growincss.css`.
class GlowFollowButton extends StatelessWidget {
  const GlowFollowButton({
    required this.following,
    required this.onPressed,
    this.busy = false,
    super.key,
  });

  final bool following;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final bg = following ? Colors.white : GlowColors.accent;
    final fg = following ? const Color(0xFF374151) : Colors.white;
    final border = following ? GlowColors.chipBorder : GlowColors.accent;
    return SizedBox(
      height: 34,
      child: TextButton(
        onPressed: busy ? null : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          minimumSize: const Size(0, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(color: border, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.pill)),
          textStyle: const TextStyle(
            fontFamily: GlowText.fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: busy
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            : Text(following ? 'Following' : 'Follow'),
      ),
    );
  }
}

/// Keadaan kosong dengan gaya `.empty-state`.
class GlowEmpty extends StatelessWidget {
  const GlowEmpty({required this.message, this.icon = Icons.inbox_outlined, super.key});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: const Color(0xFFC7BFB8)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: GlowText.fontFamily,
                fontSize: 14,
                color: GlowColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keadaan error dengan tombol coba lagi.
class GlowError extends StatelessWidget {
  const GlowError({required this.message, required this.onRetry, super.key});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40, color: Color(0xFFC7BFB8)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: GlowText.fontFamily,
                fontSize: 14,
                color: GlowColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
