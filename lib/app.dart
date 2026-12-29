import 'package:flutter/material.dart';

import 'config/app_config.dart';
import 'models/user_profile.dart';
import 'screens/landing_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/glowin_api.dart';
import 'theme/glow_theme.dart';
import 'widgets/app_session.dart';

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

  /// `false` = halaman pembuka (`/`), `true` = form login (`/login`).
  bool _showLogin = false;

  /// Profile of the signed-in account, or null when the token exists but the
  /// profile could not be loaded yet (e.g. the server was unreachable).
  GlowinUser? _user;

  @override
  void initState() {
    super.initState();
    _client.onUnauthorized = _handleUnauthorized;
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    var authenticated = false;
    GlowinUser? user;
    if (AppConfig.isApiConfigured && await _auth.hasSession()) {
      authenticated = true;
      try {
        user = await _api.getProfile();
      } on ApiException catch (error) {
        if (error.isUnauthorized) {
          // The saved token was rejected; ApiClient already cleared it.
          authenticated = false;
        }
        // Other failures (e.g. no connection) keep the session. Screens
        // show the error and offer a retry, and MainShell reloads the
        // profile once the server is reachable again.
      }
    }
    if (!mounted) return;
    setState(() {
      _isAuthenticated = authenticated;
      _user = user;
      _isLoading = false;
    });
  }

  void _handleUnauthorized() {
    if (!mounted) return;
    setState(() {
      _isAuthenticated = false;
      _user = null;
    });
  }

  Future<void> _onLogin() async {
    setState(() => _isAuthenticated = true);
    try {
      final user = await _api.getProfile();
      _setUser(user);
    } on ApiException catch (error) {
      if (!error.isUnauthorized && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profil gagal dimuat: ${error.message}')),
        );
      }
    }
  }

  void _setUser(GlowinUser user) {
    if (mounted) setState(() => _user = user);
  }

  Future<void> _onLogout() async {
    await _auth.logout();
    if (mounted) {
      setState(() {
        _isAuthenticated = false;
        _user = null;
        _showLogin = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Glow-in',
      debugShowCheckedModeBanner: false,
      theme: buildGlowTheme(),
      builder: (context, child) => AppSession(api: _api, user: _user, child: child!),
      home: _isLoading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _isAuthenticated
              ? MainShell(
                  api: _api,
                  user: _user,
                  onUserChanged: _setUser,
                  onLogout: _onLogout,
                )
              : _showLogin
                  ? LoginScreen(auth: _auth, onLogin: _onLogin)
                  : LandingScreen(onLogin: () => setState(() => _showLogin = true)),
    );
  }
}
