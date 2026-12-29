import 'package:flutter/material.dart';

/// Design tokens copied from Laravel's CSS so every Flutter screen matches the
/// web app:
///
/// - `public/assets/CSS/growincss.css` (`:root` variables + `.tweet-card`,
///   `.post-header`, `.follow-pill-btn`, `.nav-item`, `.post-btn`, ...)
/// - `public/assets/CSS/home.css`, `profile.css`, `detail.css`,
///   `notification.css`, `explore.css`
///
/// Keep the names/values in sync with those files when the Laravel side changes.
class GlowColors {
  const GlowColors._();

  // `:root` variables
  static const bg = Color(0xFFF8F6F2); // --bg-color
  static const card = Color(0xFFFFFFFF); // --card-bg
  static const textPrimary = Color(0xFF1A1A1A); // --text-primary
  static const textSecondary = Color(0xFF666666); // --text-secondary
  static const textTertiary = Color(0xFF999999); // --text-tertiary
  static const accent = Color(0xFFFF6B00); // tombol .post-btn / .follow-pill-btn
  static const accentDeep = Color(0xFFFF8C00); // --accent-orange (logo, tab aktif, badge)
  static const green = Color(0xFF2ECC71); // --accent-green
  static const border = Color(0xFFE0E0E0); // --border-color

  // Warna yang dipakai komponen spesifik di CSS Laravel
  static const postName = Color(0xFF111827); // .post-user-info .name
  static const postBody = Color(0xFF374151); // .post-body
  static const action = Color(0xFF6B7280); // .tweet-actions
  static const navInactive = Color(0xFF4A4A4A); // .nav-item
  static const navActiveBg = Color(0xFFF4F7FE); // .nav-item.active
  static const divider = Color(0xFFF3F4F6); // .post-divider
  static const hairline = Color(0xFFEEEEEE); // .top-header border
  static const cardBorder = Color(0xFFEAEAEA); // .profile-card / .leaderboard-card
  static const chipBorder = Color(0xFFE5E7EB); // .follow-pill-btn.following
  static const avatarBg = Color(0xFFE5E7EB); // .avatar
  static const unread = Color(0xFFFFF3E9);
  static const danger = Color(0xFFDC2626);
}

/// Radii taken from the same CSS.
class GlowRadii {
  const GlowRadii._();

  static const card = 24.0; // .tweet-card
  static const cardCompact = 18.0; // .detail-post-card
  static const profile = 20.0; // .profile-card
  static const media = 16.0; // .tweet-media
  static const pill = 20.0; // .follow-pill-btn
  static const button = 12.0; // .post-btn / .nav-item
  static const input = 12.0;
}

/// Typography from the CSS (Inter is the font declared in `layouts/app.blade.php`).
class GlowText {
  const GlowText._();

  static const fontFamily = 'Inter';

  static const logo = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    color: GlowColors.accentDeep,
  );

  static const pageTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: GlowColors.textPrimary,
  );

  static const sectionTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: GlowColors.textPrimary,
  );

  static const authorName = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: GlowColors.postName,
  );

  static const handle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: GlowColors.textTertiary,
  );

  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14.5,
    height: 1.6,
    fontWeight: FontWeight.w400,
    color: GlowColors.postBody,
  );

  static const action = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    color: GlowColors.action,
  );

  static const navItem = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: GlowColors.navInactive,
  );

  static const pill = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );

  static const muted = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: GlowColors.textSecondary,
  );

  static const small = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: GlowColors.textTertiary,
  );
}

/// Builds the app theme from the Laravel tokens.
ThemeData buildGlowTheme() {
  const scheme = ColorScheme.light(
    primary: GlowColors.accent,
    onPrimary: Colors.white,
    secondary: GlowColors.accentDeep,
    onSecondary: Colors.white,
    surface: GlowColors.card,
    onSurface: GlowColors.textPrimary,
    error: GlowColors.danger,
    onError: Colors.white,
    outline: GlowColors.border,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: GlowText.fontFamily,
    scaffoldBackgroundColor: GlowColors.bg,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: const AppBarTheme(
      backgroundColor: GlowColors.card,
      foregroundColor: GlowColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: GlowText.pageTitle,
      shape: Border(bottom: BorderSide(color: GlowColors.hairline)),
    ),
    cardTheme: CardThemeData(
      color: GlowColors.card,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GlowRadii.card),
        side: const BorderSide(color: Color(0x08000000)),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: GlowColors.divider,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: GlowColors.textTertiary, fontSize: 14),
      labelStyle: const TextStyle(color: GlowColors.textSecondary, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GlowRadii.input),
        borderSide: const BorderSide(color: GlowColors.border, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GlowRadii.input),
        borderSide: const BorderSide(color: GlowColors.border, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GlowRadii.input),
        borderSide: const BorderSide(color: GlowColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(GlowRadii.input),
        borderSide: const BorderSide(color: GlowColors.danger, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: GlowColors.accent,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFFFFC79E),
        disabledForegroundColor: Colors.white,
        textStyle: const TextStyle(
          fontFamily: GlowText.fontFamily,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.button)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: GlowColors.accent,
        side: const BorderSide(color: GlowColors.accent, width: 1.5),
        textStyle: const TextStyle(
          fontFamily: GlowText.fontFamily,
          fontSize: 14.5,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(GlowRadii.button)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: GlowColors.accent,
        textStyle: const TextStyle(
          fontFamily: GlowText.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: GlowColors.textPrimary,
      contentTextStyle: const TextStyle(
        fontFamily: GlowText.fontFamily,
        fontSize: 14,
        color: Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: const TextStyle(
        fontFamily: GlowText.fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: GlowColors.textPrimary,
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: GlowColors.accentDeep,
      unselectedLabelColor: GlowColors.navInactive,
      indicatorColor: GlowColors.accentDeep,
      labelStyle: TextStyle(fontFamily: GlowText.fontFamily, fontWeight: FontWeight.w700, fontSize: 15),
      unselectedLabelStyle: TextStyle(fontFamily: GlowText.fontFamily, fontWeight: FontWeight.w500, fontSize: 15),
    ),
  );
}
