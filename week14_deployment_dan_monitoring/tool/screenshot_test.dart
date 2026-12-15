// Menghasilkan screenshot UI dari widget Flutter yang sebenarnya.
// Jalankan: flutter test --update-goldens tool/screenshot_test.dart
// File ini sengaja di luar test/ agar tidak dijalankan pada `flutter test`
// biasa (golden bergantung pada font sistem).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/beta_telemetry_page.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/telemetry_service.dart';

const _roboto =
    r'D:\flutter\bin\cache\artifacts\material_fonts\roboto-regular.ttf';
const _robotoMedium =
    r'D:\flutter\bin\cache\artifacts\material_fonts\roboto-medium.ttf';
const _robotoBold =
    r'D:\flutter\bin\cache\artifacts\material_fonts\roboto-bold.ttf';
const _icons =
    r'D:\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(
      Future<ByteData>.value(ByteData.view(Uint8List.fromList(bytes).buffer)),
    );
  }
  await loader.load();
}

ThemeData _theme() {
  return ThemeData(
    fontFamily: 'Roboto',
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    useMaterial3: true,
  );
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', [_roboto, _robotoMedium, _robotoBold]);
    await _loadFont('MaterialIcons', [_icons]);
  });

  testWidgets('screenshot layar telemetry beta', (tester) async {
    tester.view.physicalSize = const Size(960, 1320);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final telemetry = TelemetryService.localOnly(
      statusMessage:
          'Firebase belum dikonfigurasi pada lingkungan ini. '
          'Aplikasi berjalan di mode lokal: event dan error tidak dikirim '
          'ke server.',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: _theme(),
        home: BetaTelemetryPage(telemetry: telemetry),
      ),
    );
    await tester.tap(find.byKey(const Key('log-beta-event-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('send-nonfatal-button')));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('../screenshots/10-telemetry-screen.png'),
    );
  });
}
