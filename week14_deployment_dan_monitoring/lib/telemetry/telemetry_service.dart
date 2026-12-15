import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'log_sanitizer.dart';

enum TelemetryMode { firebase, localOnly }

typedef AnalyticsEventLogger = Future<void> Function(
  String name,
  Map<String, Object> parameters,
);

typedef CrashRecorder = Future<void> Function(
  Object error,
  StackTrace stack, {
  required bool fatal,
  String? reason,
});

/// Satu event telemetry yang dicatat di memori. Dipakai untuk demonstrasi
/// mode lokal ketika Firebase belum dikonfigurasi.
@immutable
class CapturedTelemetryEvent {
  const CapturedTelemetryEvent({
    required this.name,
    required this.parameters,
    required this.recordedAt,
  });

  final String name;
  final Map<String, Object> parameters;
  final DateTime recordedAt;

  @override
  String toString() => '$name ${parameters.toString()}';
}

/// Pembungkus tipis Crashlytics + Analytics.
///
/// Dua mode:
/// - [TelemetryMode.firebase]: event dan error benar-benar dikirim ke Firebase.
/// - [TelemetryMode.localOnly]: Firebase belum tersedia; event/error hanya
///   dicatat lokal dan dicetak ke console (tidak dikirim ke server).
///
/// Pemisahan ini membuat aplikasi tetap berjalan saat konfigurasi Firebase
/// belum ada, tanpa berpura-pura bahwa data sudah terkirim.
class TelemetryService {
  TelemetryService._(
    this.mode,
    this.statusMessage,
    this._analyticsLogger,
    this._crashRecorder,
  );

  factory TelemetryService.localOnly({required String statusMessage}) {
    return TelemetryService._(
      TelemetryMode.localOnly,
      statusMessage,
      null,
      null,
    );
  }

  factory TelemetryService.withFirebase({
    required String statusMessage,
    required AnalyticsEventLogger analyticsLogger,
    required CrashRecorder crashRecorder,
  }) {
    return TelemetryService._(
      TelemetryMode.firebase,
      statusMessage,
      analyticsLogger,
      crashRecorder,
    );
  }

  static const String betaFeedbackEventName = 'beta_feedback_sent';

  /// Fatal crash hanya boleh dipicu pada build/perangkat uji. Flag ini harus
  /// diaktifkan eksplisit lewat `--dart-define=ALLOW_FATAL_TEST=true`.
  static const bool allowFatalTest = bool.fromEnvironment('ALLOW_FATAL_TEST');

  final TelemetryMode mode;
  final String statusMessage;
  final AnalyticsEventLogger? _analyticsLogger;
  final CrashRecorder? _crashRecorder;
  final List<CapturedTelemetryEvent> _events = <CapturedTelemetryEvent>[];
  final List<String> _errorReports = <String>[];

  bool get isFirebaseReady => mode == TelemetryMode.firebase;
  bool get canSendFatalTest => isFirebaseReady && allowFatalTest;
  int get capturedEventCount => _events.length;
  int get capturedErrorCount => _errorReports.length;
  List<CapturedTelemetryEvent> get capturedEvents =>
      List<CapturedTelemetryEvent>.unmodifiable(_events);

  String get modeLabel =>
      isFirebaseReady ? 'Firebase aktif' : 'Mode lokal (tidak dikirim)';

  /// Event non-sensitif untuk evaluasi beta. Parameter hanya nama layar yang
  /// sudah dinormalisasi, bukan isi formulir/email/token.
  Future<String> logBetaFeedbackSent({required String screenName}) async {
    final safeScreen = sanitizeEventName(screenName);
    final parameters = <String, Object>{'screen_name': safeScreen};
    _events.add(
      CapturedTelemetryEvent(
        name: betaFeedbackEventName,
        parameters: Map<String, Object>.unmodifiable(parameters),
        recordedAt: DateTime.now(),
      ),
    );
    debugPrint(
      sanitizeLog(
        '[telemetry] event=$betaFeedbackEventName '
        'screen_name=$safeScreen mode=${mode.name}',
      ),
    );

    final logger = _analyticsLogger;
    if (logger != null) {
      await logger(betaFeedbackEventName, parameters);
      return 'Event $betaFeedbackEventName dikirim ke Firebase Analytics '
          '(screen_name=$safeScreen).';
    }
    return 'Mode lokal: event $betaFeedbackEventName tercatat di perangkat '
        '(screen_name=$safeScreen), tidak dikirim ke server.';
  }

  /// Mengirim satu error non-fatal buatan untuk memastikan jalur Crashlytics
  /// bekerja tanpa membuat aplikasi berhenti.
  Future<String> recordTestNonFatalError() async {
    final error = Exception(
      'Uji non-fatal dari layar beta. Tidak ada data pribadi.',
    );
    _errorReports.add(error.toString());
    debugPrint(sanitizeLog('[telemetry] non-fatal error: $error'));

    final recorder = _crashRecorder;
    if (recorder != null) {
      await recorder(
        error,
        StackTrace.current,
        fatal: false,
        reason: 'beta_nonfatal_test',
      );
      return 'Error non-fatal uji dikirim ke Crashlytics sebagai non-fatal.';
    }
    return 'Mode lokal: error non-fatal uji dicatat lokal, '
        'tidak dikirim ke Crashlytics.';
  }

  /// Hanya untuk perangkat uji. Tidak dipanggil pada demonstrasi ini karena
  /// tidak ada perangkat/Firebase yang valid.
  Future<Never> sendTestFatalError() async {
    if (!isFirebaseReady) {
      throw StateError('Firebase belum aktif, fatal test dibatalkan.');
    }
    if (!allowFatalTest) {
      throw StateError(
        'Fatal test dinonaktifkan. Jalankan dengan '
        '--dart-define=ALLOW_FATAL_TEST=true pada perangkat uji.',
      );
    }
    throw StateError(
      'Fatal test crash dimulai. Hanya untuk build/perangkat uji.',
    );
  }
}

/// Inisialisasi Firebase yang aman: jika konfigurasi belum ada, aplikasi turun
/// ke mode lokal alih-alih crash saat start.
class TelemetryBootstrap {
  static Future<TelemetryService> initialize({
    bool installGlobalErrorHandlers = true,
    bool enableAnalytics = true,
  }) async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final crashlytics = FirebaseCrashlytics.instance;
      final analytics = FirebaseAnalytics.instance;

      if (installGlobalErrorHandlers) {
        FlutterError.onError = crashlytics.recordFlutterFatalError;
        PlatformDispatcher.instance.onError = (error, stack) {
          crashlytics.recordError(error, stack, fatal: true);
          return true;
        };
      }

      if (enableAnalytics) {
        await analytics.setAnalyticsCollectionEnabled(true);
      }

      return TelemetryService.withFirebase(
        statusMessage:
            'Firebase aktif. Crashlytics dan Analytics siap menerima data.',
        analyticsLogger: (name, parameters) =>
            analytics.logEvent(name: name, parameters: parameters),
        crashRecorder: (error, stack, {required fatal, reason}) =>
            crashlytics.recordError(error, stack, reason: reason, fatal: fatal),
      );
    } catch (error) {
      final reason = sanitizeLog(error.toString());
      debugPrint(
        sanitizeLog(
          '[telemetry] Firebase tidak tersedia, fallback lokal: $reason',
        ),
      );
      final shortReason = reason.length > 140
          ? '${reason.substring(0, 140)}...'
          : reason;
      return TelemetryService.localOnly(
        statusMessage:
            'Firebase belum dikonfigurasi ($shortReason). '
            'Aplikasi berjalan di mode lokal: event dan error tidak dikirim '
            'ke server.',
      );
    }
  }
}
