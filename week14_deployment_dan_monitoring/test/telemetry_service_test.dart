import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_dan_monitoring/telemetry/telemetry_service.dart';

void main() {
  test('mode lokal mencatat event tanpa mengirim ke server', () async {
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    final message = await telemetry.logBetaFeedbackSent(screenName: 'Home');

    expect(telemetry.isFirebaseReady, isFalse);
    expect(telemetry.capturedEventCount, 1);
    expect(telemetry.capturedEvents.single.name, 'beta_feedback_sent');
    expect(telemetry.capturedEvents.single.parameters, {'screen_name': 'home'});
    expect(message, contains('Mode lokal'));
    expect(message, contains('tidak dikirim'));
  });

  test('mode lokal mencatat error non-fatal tanpa melempar', () async {
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    final message = await telemetry.recordTestNonFatalError();

    expect(telemetry.capturedErrorCount, 1);
    expect(message, contains('Mode lokal'));
    expect(message, contains('Crashlytics'));
  });

  test('mode firebase memakai logger dan recorder yang disuntikkan', () async {
    String? loggedName;
    Map<String, Object?>? loggedParameters;
    bool? recordedFatal;
    String? recordedReason;

    final telemetry = TelemetryService.withFirebase(
      statusMessage: 'Firebase aktif',
      analyticsLogger: (name, parameters) async {
        loggedName = name;
        loggedParameters = parameters;
      },
      crashRecorder: (error, stack, {required fatal, reason}) async {
        recordedFatal = fatal;
        recordedReason = reason;
      },
    );

    await telemetry.logBetaFeedbackSent(screenName: 'Home');
    await telemetry.recordTestNonFatalError();

    expect(telemetry.isFirebaseReady, isTrue);
    expect(loggedName, 'beta_feedback_sent');
    expect(loggedParameters, {'screen_name': 'home'});
    expect(recordedFatal, isFalse);
    expect(recordedReason, 'beta_nonfatal_test');
  });

  test('fatal test ditolak jika flag tidak aktif', () async {
    final telemetry = TelemetryService.withFirebase(
      statusMessage: 'Firebase aktif',
      analyticsLogger: (name, parameters) async {},
      crashRecorder: (error, stack, {required fatal, reason}) async {},
    );

    expect(telemetry.canSendFatalTest, isFalse);
    await expectLater(
      telemetry.sendTestFatalError(),
      throwsA(isA<StateError>()),
    );
  });

  test('nama layar sensitif tidak ikut terkirim sebagai parameter', () async {
    final telemetry = TelemetryService.localOnly(
      statusMessage: 'Firebase belum dikonfigurasi',
    );

    await telemetry.logBetaFeedbackSent(screenName: 'anval@example.com');

    expect(
      telemetry.capturedEvents.single.parameters['screen_name'],
      'anval_example_com',
    );
  });
}
