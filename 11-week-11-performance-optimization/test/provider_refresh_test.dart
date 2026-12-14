import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:campus_notify/data/announcement_repository.dart';
import 'package:campus_notify/perf/perf_counters.dart';
import 'package:campus_notify/providers/announcements_provider.dart';

void main() {
  setUp(PerfCounters.reset);

  test('refresh memakai cache lebih dulu lalu revalidate (SWR)', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);
    final container = ProviderContainer(
      overrides: <Override>[
        announcementRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    final first = await container.read(announcementFeedProvider.future);
    expect(first.items, hasLength(12));
    expect(repository.networkRequestCount, 1);

    await container.read(announcementFeedProvider.notifier).refresh();

    // Satu cache hit untuk tampilan instan + satu request untuk revalidate.
    expect(repository.cacheHitCount, 1);
    expect(repository.networkRequestCount, 2);
    expect(PerfCounters.cacheHits, 1);
    expect(
      container.read(announcementFeedProvider).value?.items,
      hasLength(12),
    );
  });

  test('loadMore menambah item dan selector jumlah ikut berubah', () async {
    final repository = MockAnnouncementRepository(latency: Duration.zero);
    final container = ProviderContainer(
      overrides: <Override>[
        announcementRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(announcementFeedProvider.future);
    expect(container.read(announcementCountProvider), 12);

    await container.read(announcementFeedProvider.notifier).loadMore();

    expect(container.read(announcementCountProvider), 24);
    expect(container.read(announcementFeedProvider).value?.hasMore, isTrue);
  });
}
