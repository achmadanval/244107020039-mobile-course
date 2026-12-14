import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

/// Driver host: menyimpan timeline + counter ke path yang ditentukan lewat
/// environment variable `BENCH_OUTPUT`.
///
/// Contoh:
/// ```powershell
/// $env:BENCH_OUTPUT='build/performance/after.json'
/// flutter drive --profile ... --driver=test_driver/integration_test.dart
/// ```
Future<void> main() => integrationDriver(
  responseDataCallback: (Map<String, dynamic>? data) async {
    final path =
        Platform.environment['BENCH_OUTPUT'] ??
        'build/performance/latest.json';
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data ?? <String, dynamic>{}),
    );
    stdout.writeln('Performance data ditulis ke ${file.path}');
  },
);
