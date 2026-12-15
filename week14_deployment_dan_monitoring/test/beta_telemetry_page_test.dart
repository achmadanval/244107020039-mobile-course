import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/beta_telemetry_page.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/telemetry_service.dart';

Widget _wrap(TelemetryService telemetry) {
  return MaterialApp(home: BetaTelemetryPage(telemetry: telemetry));
}

void _useTallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('menampilkan versi, build number, dan mode lokal', (
    tester,
  ) async {
    _useTallSurface(tester);
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await tester.pumpWidget(_wrap(telemetry));

    expect(find.text('Telemetry & beta'), findsOneWidget);
    expect(find.text('1.1.0'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('1.1.0+2'), findsOneWidget);
    expect(find.text('Mode lokal (tidak dikirim)'), findsOneWidget);
  });

  testWidgets('tombol event mencatat beta_feedback_sent', (tester) async {
    _useTallSurface(tester);
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await tester.pumpWidget(_wrap(telemetry));
    await tester.tap(find.byKey(const Key('log-beta-event-button')));
    await tester.pumpAndSettle();

    expect(telemetry.capturedEventCount, 1);
    expect(find.byKey(const Key('telemetry-result')), findsOneWidget);
    expect(find.textContaining('Mode lokal'), findsWidgets);
  });

  testWidgets('tombol non-fatal mencatat error uji', (tester) async {
    _useTallSurface(tester);
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await tester.pumpWidget(_wrap(telemetry));
    await tester.tap(find.byKey(const Key('send-nonfatal-button')));
    await tester.pumpAndSettle();

    expect(telemetry.capturedErrorCount, 1);
    expect(find.textContaining('error non-fatal'), findsWidgets);
  });

  testWidgets('fatal test tampil nonaktif tanpa flag', (tester) async {
    _useTallSurface(tester);
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await tester.pumpWidget(_wrap(telemetry));

    expect(find.textContaining('Fatal test dinonaktifkan'), findsOneWidget);
  });
}
