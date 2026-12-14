import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:campus_notify/benchmark/benchmark_app.dart';
import 'package:campus_notify/perf/frame_metrics.dart';
import 'package:campus_notify/perf/perf_counters.dart';

/// Skenario yang sama untuk baseline (`LEGACY_UI=true`) dan versi optimasi:
///
/// 1. buka daftar,
/// 2. fling/scroll cepat 3x,
/// 3. kembali ke atas, buka detail, kembali,
/// 4. pull-to-refresh,
/// 5. 5x navigasi detail <-> daftar untuk pemeriksaan memori.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('benchmark skenario daftar pengumuman', (tester) async {
    PerfCounters.reset();
    await tester.pumpWidget(const BenchmarkApp());
    await _waitForList(tester);

    final recorder = FrameMetricsRecorder();
    late FrameMetricsSummary customSummary;

    await binding.watchPerformance(() async {
      recorder.start();

      for (var round = 0; round < 3; round++) {
        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, -1400),
          5000,
        );
        await _settle(tester);
      }

      // Kembali ke atas lalu buka detail pertama.
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 5000),
        6000,
      );
      await _settle(tester);

      final firstTile = find.byKey(const ValueKey<String>('announcement-1'));
      expect(firstTile, findsOneWidget);
      await tester.tap(firstTile);
      await _settle(tester);
      expect(find.text('Pengumuman'), findsWidgets);

      await tester.pageBack();
      await _settle(tester);

      // Pull-to-refresh.
      await tester.drag(
        find.byType(ListView).first,
        const Offset(0, 420),
      );
      await tester.pump();
      await Future<void>.delayed(const Duration(seconds: 3));
      await _settle(tester);

      customSummary = await recorder.stop();
    });

    final counters = PerfCounters.snapshot();

    // Pastikan item pertama terlihat sebelum loop navigasi memori.
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, 5000),
      6000,
    );
    await _settle(tester);

    // Pemeriksaan memori: navigasi detail <-> daftar 5x, lalu bandingkan RSS.
    final rssBefore = ProcessInfo.currentRss;
    for (var i = 0; i < 5; i++) {
      await tester.tap(
        find.byKey(const ValueKey<String>('announcement-1')),
        warnIfMissed: false,
      );
      await _settle(tester);
      await tester.pageBack();
      await _settle(tester);
    }
    final rssAfter = ProcessInfo.currentRss;

    binding.reportData ??= <String, dynamic>{};
    binding.reportData!['custom_frames'] = customSummary.toJson();
    binding.reportData!['counters'] = counters;
    binding.reportData!['memory'] = <String, Object?>{
      'rss_before_bytes': rssBefore,
      'rss_after_bytes': rssAfter,
      'rss_delta_bytes': rssAfter - rssBefore,
      'navigation_cycles': 5,
    };
  });
}

Future<void> _waitForList(WidgetTester tester) async {
  for (var attempt = 0; attempt < 40; attempt++) {
    await tester.pump(const Duration(milliseconds: 250));
    if (find.byType(ListView).evaluate().isNotEmpty) return;
  }
  fail('Daftar pengumuman tidak muncul dalam batas waktu.');
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await Future<void>.delayed(const Duration(milliseconds: 250));
  await tester.pumpAndSettle(
    const Duration(milliseconds: 80),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 8),
  );
}
