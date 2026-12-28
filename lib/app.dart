import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/glowin_api.dart';

class GlowinApp extends StatefulWidget {
  const GlowinApp({super.key});

  @override
  State<GlowinApp> createState() => _GlowinAppState();
}

class _GlowinAppState extends State<GlowinApp> {
  final ApiClient _client = ApiClient();
  late final AuthService _auth = AuthService(_client);
  late final GlowinApi _api = GlowinApi(_client);
  bool _isLoading = true;
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    _client.onUnauthorized = _handleUnauthorized;
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final hasSession = AppConfig.isApiConfigured && await _auth.hasSession();
    if (!mounted) return;
    setState(() {
      _isAuthenticated = hasSession;
      _isLoading = false;
    });
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    setState(() => _isAuthenticated = false);
  }

  void _onLogin() {
    setState(() => _isAuthenticated = true);
  }

  Future<void> _onLogout() async {
    await _auth.logout();
    if (mounted) setState(() => _isAuthenticated = false);
  }

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFFFF6B00);
    return MaterialApp(
      title: 'Glowin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          primary: accent,
          surface: const Color(0xFFFCFAF8),
        ),
        scaffoldBackgroundColor: const Color(0xFFFCFAF8),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFCFAF8),
          foregroundColor: Color(0xFF26211E),
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE9E2DC)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE9E2DC)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: accent, width: 1.5),
          ),
        ),
        useMaterial3: true,
      ),
      home: _isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _isAuthenticated
              ? MainShell(api: _api, onLogout: _onLogout)
              : LoginScreen(auth: _auth, onLogin: _onLogin),
    );
  }
}