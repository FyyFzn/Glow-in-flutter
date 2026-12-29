import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';

/// Loads API configuration. The bundled `.env.example` is the default; a
/// developer-specific `.env` is used instead when it is bundled too (add it
/// under `assets:` in pubspec.yaml). `--dart-define` overrides both.
Future<void> _loadEnvironment() async {
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    try {
      await dotenv.load(fileName: '.env.example');
    } catch (_) {
      // AppConfig reports that the API is not configured.
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _loadEnvironment();
  runApp(const GlowinApp());
}
