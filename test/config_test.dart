import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:glowin_flutter/config/app_config.dart';

void main() {
  setUpAll(() async {
    dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000');
  });

  group('AppConfig.resolveUrl', () {
    test('keeps absolute URLs', () {
      expect(AppConfig.resolveUrl('https://example.com/a.jpg'), 'https://example.com/a.jpg');
    });

    test('prefixes relative media paths with the API origin', () {
      expect(AppConfig.resolveUrl('/avatars/avatar_1_1.jpg'), 'http://10.0.2.2:8000/avatars/avatar_1_1.jpg');
      expect(AppConfig.resolveUrl('avatars/a.jpg'), 'http://10.0.2.2:8000/avatars/a.jpg');
    });

    test('returns null for empty values', () {
      expect(AppConfig.resolveUrl(null), isNull);
      expect(AppConfig.resolveUrl('  '), isNull);
    });

    test('keeps the base path when the API is served from a sub-folder', () {
      dotenv.loadFromString(envString: 'API_BASE_URL=http://10.0.2.2:8000/glowin/');
      expect(AppConfig.resolveUrl('/avatars/a.jpg'), 'http://10.0.2.2:8000/glowin/avatars/a.jpg');
    });
  });
}
