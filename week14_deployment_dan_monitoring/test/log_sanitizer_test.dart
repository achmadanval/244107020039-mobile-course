import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/log_sanitizer.dart';

void main() {
  group('sanitizeLog', () {
    test('menyamarkan alamat email', () {
      expect(
        sanitizeLog('user anval@example.com gagal login'),
        'user [EMAIL_REDACTED] gagal login',
      );
    });

    test('menyamarkan bearer token', () {
      expect(
        sanitizeLog('Authorization: Bearer abc.def-123'),
        contains('[TOKEN_REDACTED]'),
      );
    });

    test('menyamarkan pasangan key rahasia', () {
      final result = sanitizeLog(
        'api_key=rahasia123 token: abcdef password = p@ss',
      );
      expect(result, contains('[SECRET_REDACTED]'));
      expect(result, isNot(contains('rahasia123')));
      expect(result, isNot(contains('p@ss')));
    });

    test('menyamarkan Google API key', () {
      expect(
        sanitizeLog('key AIzaSyDUMMY1234567890abcdef'),
        contains('[GOOGLE_API_KEY_REDACTED]'),
      );
    });

    test('menyamarkan UUID', () {
      expect(
        sanitizeLog('userId=123e4567-e89b-12d3-a456-426614174000'),
        contains('[UUID_REDACTED]'),
      );
    });

    test('menyamarkan hex panjang', () {
      expect(
        sanitizeLog('session 0123456789abcdef0123456789abcdef'),
        contains('[HEX_SECRET_REDACTED]'),
      );
    });

    test('menyamarkan query URL privat', () {
      expect(
        sanitizeLog('GET https://api.example.com/data?token=abc&user=1'),
        'GET https://api.example.com/data?[QUERY_REDACTED]',
      );
    });

    test('teks aman tidak diubah', () {
      const safe = 'Gagal memuat daftar tugas pada layar home';
      expect(sanitizeLog(safe), safe);
    });
  });

  group('sanitizeEventName', () {
    test('menormalkan spasi dan karakter asing', () {
      expect(sanitizeEventName('Home Screen'), 'home_screen');
      expect(sanitizeEventName('  Profil@@@User  '), 'profil_user');
    });

    test('mengembalikan unknown jika kosong', () {
      expect(sanitizeEventName('   '), 'unknown');
      expect(sanitizeEventName('@@@'), 'unknown');
    });

    test('membatasi panjang nama', () {
      final result = sanitizeEventName('a' * 80);
      expect(result.length, 40);
    });
  });
}
