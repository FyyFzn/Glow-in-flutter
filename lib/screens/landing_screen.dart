import 'package:flutter/material.dart';

import '../theme/glow_theme.dart';

/// Halaman pembuka publik. Padanan `landing.blade.php` + `landing.css`.
///
/// Tombol **Masuk** membuka halaman login. Tombol **Buat akun** tidak
/// disertakan karena Laravel tidak menyediakan endpoint register API (route
/// `register` hanya halaman web berbasis session).
class LandingScreen extends StatelessWidget {
  const LandingScreen({required this.onLogin, super.key});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          children: [
            // `.landing-nav`
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Icon(Icons.chat_bubble_rounded, color: GlowColors.accentDeep, size: 24),
                  const SizedBox(width: 10),
                  Text('Glow-in', style: GlowText.logo.copyWith(fontSize: 20)),
                  const Spacer(),
                  OutlinedButton(onPressed: onLogin, child: const Text('Masuk')),
                ],
              ),
            ),
            // `.landing-hero`
            Container(
              margin: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7F0),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFFFE6D2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFFE0C7)),
                    ),
                    child: const Text(
                      'Selamat datang di Glow-in',
                      style: TextStyle(
                        fontFamily: GlowText.fontFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: GlowColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: 'Berbagi cerita, '),
                        TextSpan(
                          text: 'bertemu spesialis',
                          style: TextStyle(color: GlowColors.accent),
                        ),
                        TextSpan(text: ' favoritmu.'),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: GlowText.fontFamily,
                      fontSize: 28,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: GlowColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Tulis postingan, komentar, dan ikuti akun lain di satu tempat. '
                    'Butuh saran dari ahlinya? Cari spesialis dan buat janji temu dengan mudah.',
                    style: GlowText.muted.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onLogin,
                      style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                      icon: const Icon(Icons.login, size: 18),
                      label: const Text('Masuk'),
                    ),
                  ),
                ],
              ),
            ),
            // `.landing-section` + `.landing-features`
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Apa saja yang bisa kamu lakukan?', style: GlowText.sectionTitle),
                  const SizedBox(height: 14),
                  const _Feature(
                    icon: Icons.edit_outlined,
                    title: 'Berbagi cerita',
                    body: 'Tulis postingan, unggah foto, dan berkomentar di postingan orang lain.',
                  ),
                  const _Feature(
                    icon: Icons.medical_services_outlined,
                    title: 'Temukan spesialis',
                    body: 'Lihat profil spesialis dan pilih yang paling sesuai dengan kebutuhanmu.',
                  ),
                  const _Feature(
                    icon: Icons.event_available_outlined,
                    title: 'Booking janji temu',
                    body: 'Buat janji temu dengan spesialis dan pantau statusnya di My Bookings.',
                  ),
                  const _Feature(
                    icon: Icons.bar_chart_outlined,
                    title: 'Naik peringkat',
                    body: 'Ikuti leaderboard dan kumpulkan poin dari aktivitasmu.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: GlowColors.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Gabung bareng komunitas Glow-in', style: GlowText.sectionTitle),
                    const SizedBox(height: 8),
                    Text(
                      'Masuk untuk mulai berbagi dan terhubung dengan orang lain.',
                      style: GlowText.muted.copyWith(height: 1.6),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAEAEA)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4EC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: GlowColors.accent, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: GlowText.fontFamily,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: GlowColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(body, style: GlowText.muted.copyWith(fontSize: 13.5, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
