import 'package:flutter/material.dart';

import '../app_info.dart';
import 'telemetry_service.dart';

/// Layar khusus pengujian telemetry. Aman dipakai pada build beta karena hanya
/// mengirim event non-sensitif dan error non-fatal buatan.
class BetaTelemetryPage extends StatefulWidget {
  const BetaTelemetryPage({super.key, required this.telemetry});

  final TelemetryService telemetry;

  @override
  State<BetaTelemetryPage> createState() => _BetaTelemetryPageState();
}

class _BetaTelemetryPageState extends State<BetaTelemetryPage> {
  String? _lastResult;
  bool _busy = false;

  Future<void> _run(Future<String> Function() action) async {
    setState(() {
      _busy = true;
      _lastResult = null;
    });
    try {
      final message = await action();
      if (!mounted) {
        return;
      }
      setState(() => _lastResult = message);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _lastResult = 'Gagal: $error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final telemetry = widget.telemetry;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Telemetry & beta')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kandidat beta', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    _InfoRow(label: 'Versi aplikasi', value: appVersionName),
                    _InfoRow(label: 'Build number', value: '$appBuildNumber'),
                    _InfoRow(label: 'Versi lengkap', value: appVersionLabel),
                    _InfoRow(
                      label: 'Mode telemetry',
                      value: telemetry.modeLabel,
                    ),
                    const SizedBox(height: 8),
                    Text(telemetry.statusMessage),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Event Analytics', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Nama event: beta_feedback_sent\n'
              'Parameter: screen_name (hanya nama layar, bukan data pribadi)',
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              key: const Key('log-beta-event-button'),
              onPressed: _busy
                  ? null
                  : () => _run(
                      () => telemetry.logBetaFeedbackSent(screenName: 'home'),
                    ),
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('Kirim event beta_feedback_sent'),
            ),
            const SizedBox(height: 24),
            Text('Crashlytics', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Kirim satu error non-fatal buatan untuk memastikan jalur '
              'pelaporan berfungsi tanpa membuat aplikasi berhenti.',
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              key: const Key('send-nonfatal-button'),
              onPressed: _busy
                  ? null
                  : () => _run(telemetry.recordTestNonFatalError),
              icon: const Icon(Icons.bug_report_outlined),
              label: const Text('Kirim error non-fatal uji'),
            ),
            const SizedBox(height: 8),
            Text(
              telemetry.canSendFatalTest
                  ? 'Fatal test AKTIF. Hanya jalankan pada perangkat uji.'
                  : 'Fatal test dinonaktifkan (butuh build Firebase + '
                        'ALLOW_FATAL_TEST=true pada perangkat uji).',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            if (!telemetry.isFirebaseReady)
              Card(
                color: theme.colorScheme.surfaceContainerHighest,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Demonstrasi alternatif (mode lokal)',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Firebase belum dikonfigurasi pada lingkungan ini. '
                        'Aplikasi tetap mencatat event/error secara lokal '
                        'agar kontrak event dapat diuji tanpa mengirim data:',
                      ),
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'Event tercatat',
                        value: '${telemetry.capturedEventCount}',
                      ),
                      _InfoRow(
                        label: 'Error tercatat',
                        value: '${telemetry.capturedErrorCount}',
                      ),
                    ],
                  ),
                ),
              ),
            if (_lastResult != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_lastResult!, key: const Key('telemetry-result')),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Privasi: jangan kirim isi formulir, email, token, ID pengguna, '
              'atau URL privat ke Analytics, Crashlytics, maupun AI.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 130, child: Text(label)),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
