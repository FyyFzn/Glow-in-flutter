import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:glowin_flutter/app.dart';

/// Widget tests for the public entry flow: landing page -> login form.
/// They use a mocked HTTP layer (no Laravel server) and mocked secure storage.
void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  testWidgets('shows the landing page first (Laravel "/")', (tester) async {
    await tester.pumpWidget(const GlowinApp());
    await tester.pumpAndSettle();

    expect(find.text('Glow-in'), findsOneWidget);
    expect(find.text('Selamat datang di Glow-in'), findsOneWidget);
    expect(find.text('Berbagi cerita'), findsOneWidget);
    expect(find.text('Temukan spesialis'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
  });

  testWidgets('tapping Masuk opens the login form with Username and Password', (tester) async {
    await tester.pumpWidget(const GlowinApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(find.text('Masuk dengan token Sanctum'), findsNothing);
  });

  testWidgets('login form validates empty fields with Laravel-style messages', (tester) async {
    await tester.pumpWidget(const GlowinApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
  });
}
