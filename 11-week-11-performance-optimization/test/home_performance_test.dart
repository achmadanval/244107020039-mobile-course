import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/benchmark/benchmark_app.dart';
import 'package:campus_notify/data/announcement_repository.dart';
import 'package:campus_notify/perf/perf_counters.dart';
import 'package:campus_notify/providers/announcements_provider.dart';

void main() {
  setUp(PerfCounters.reset);

  testWidgets('ListView.builder hanya membangun item halaman pertama', (
    tester,
  ) async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);

    await tester.pumpWidget(
      BenchmarkApp(
        overrides: <Override>[
          announcementRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const ValueKey<String>('announcement-1')), findsOneWidget);
    expect(find.text('12 item'), findsOneWidget);
    // Item halaman kedua belum pernah diminta.
    expect(find.byKey(const ValueKey<String>('announcement-20')), findsNothing);
    expect(repository.networkRequestCount, 1);
    // Dengan builder, jumlah kartu yang dibangun jauh di bawah 72.
    expect(PerfCounters.tileBuilds, lessThan(20));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('scroll mendekati bawah memuat halaman berikutnya', (
    tester,
  ) async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);

    await tester.pumpWidget(
      BenchmarkApp(
        overrides: <Override>[
          announcementRepositoryProvider.overrideWithValue(repository),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(repository.networkRequestCount, greaterThanOrEqualTo(2));
    // Badge ikut berubah karena selector jumlah item.
    final badge = tester.widget<Text>(find.textContaining('item'));
    final count = int.parse(badge.data!.split(' ').first);
    expect(count, greaterThan(12));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
