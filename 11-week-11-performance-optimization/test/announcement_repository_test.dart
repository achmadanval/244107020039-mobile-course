import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/config/app_config.dart';
import 'package:campus_notify/data/announcement_repository.dart';
import 'package:campus_notify/perf/perf_counters.dart';

void main() {
  setUp(PerfCounters.reset);

  test('fetch pertama memakai jaringan dan berisi satu halaman', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);

    final result = await repository.fetchPage(page: 0);

    expect(result.items, hasLength(AppConfig.pageSize));
    expect(result.fromCache, isFalse);
    expect(result.hasMore, isTrue);
    expect(repository.networkRequestCount, 1);
    expect(repository.cacheHitCount, 0);
    expect(PerfCounters.networkFetches, 1);
  });

  test('fetch halaman yang sama kedua kali memakai cache', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);

    await repository.fetchPage(page: 0);
    final cached = await repository.fetchPage(page: 0);

    expect(cached.fromCache, isTrue);
    expect(cached.isStale, isFalse);
    expect(repository.networkRequestCount, 1);
    expect(repository.cacheHitCount, 1);
    expect(PerfCounters.cacheHits, 1);
  });

  test('cache kedaluwarsa ditandai stale (stale-while-revalidate)', () async {
    final repository = MockAnnouncementRepository(
      latency: Duration.zero,
      ttl: const Duration(milliseconds: 1),
    );

    await repository.fetchPage(page: 0);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final stale = await repository.fetchPage(page: 0);

    expect(stale.fromCache, isTrue);
    expect(stale.isStale, isTrue);
  });

  test('forceRefresh menembus cache dan memperbarui data', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);

    await repository.fetchPage(page: 0);
    final refreshed = await repository.fetchPage(
      page: 0,
      forceRefresh: true,
    );

    expect(refreshed.fromCache, isFalse);
    expect(repository.networkRequestCount, 2);
  });

  test('halaman terakhir tidak menandai hasMore', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);
    final lastPage =
        (AppConfig.totalItems / AppConfig.pageSize).ceil() - 1;

    final result = await repository.fetchPage(page: lastPage);

    expect(result.items, hasLength(AppConfig.pageSize));
    expect(result.hasMore, isFalse);
  });
}
