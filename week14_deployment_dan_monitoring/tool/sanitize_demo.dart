// Demonstrasi penyamaran log sebelum dikirim ke layanan monitoring atau AI.
// Semua nilai di bawah adalah DUMMY, bukan kredensial nyata.
// ignore_for_file: avoid_print
import 'package:week14_deployment_dan_monitoring/telemetry/log_sanitizer.dart';

void main() {
  const raw = '''
2026-12-15T08:00:00Z ERROR Gagal sync untuk user anval@example.com
Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.dummy.payload
userId=123e4567-e89b-12d3-a456-426614174000
GET https://api.example.com/v1/tasks?token=abc123&email=anval@example.com
api_key=AIzaSyDUMMY1234567890abcdef
session=0123456789abcdef0123456789abcdef
''';

  print('--- LOG MENTAH (JANGAN DIKIRIM) ---');
  print(raw.trim());
  print('');
  print('--- LOG SETELAH DISAMARKAN (AMAN UNTUK LAPORAN/AI) ---');
  print(sanitizeLog(raw).trim());
}
