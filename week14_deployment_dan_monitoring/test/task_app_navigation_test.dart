import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_dan_monitoring/main.dart';
import 'package:week14_deployment_dan_monitoring/task_service.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/telemetry_service.dart';

import 'support/fake_task_repository.dart';

void main() {
  testWidgets('tombol Telemetry di AppBar membuka layar Telemetry & beta', (
    tester,
  ) async {
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await tester.pumpWidget(
      TaskApp(service: TaskService(FakeTaskRepository()), telemetry: telemetry),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('open-telemetry-button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('open-telemetry-button')));
    await tester.pumpAndSettle();

    expect(find.text('Telemetry & beta'), findsOneWidget);
    expect(find.text('Kandidat beta'), findsOneWidget);
    expect(find.text('1.1.0+2'), findsOneWidget);
  });
}
