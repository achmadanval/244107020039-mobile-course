import '../config/app_config.dart';
import '../perf/perf_counters.dart';
import 'announcements.dart';

/// Hasil satu halaman pengumuman dari repository.
class AnnouncementPageResult {
  const AnnouncementPageResult({
    required this.items,
    required this.page,
    required this.fetchedAt,
    required this.fromCache,
    required this.isStale,
    required this.hasMore,
  });

  final List<Announcement> items;
  final int page;
  final DateTime fetchedAt;
  final bool fromCache;
  final bool isStale;
  final bool hasMore;
}

/// Kontrak repository agar UI mudah diuji dengan fake.
abstract class AnnouncementRepository {
  Future<AnnouncementPageResult> fetchPage({
    required int page,
    int pageSize = AppConfig.pageSize,
    bool forceRefresh = false,
  });

  Future<void> clearCache();

  void dispose();
}

/// Repository mock dengan dua lapis optimasi:
///
/// 1. **Pagination** — hanya `pageSize` item yang diambil per request.
/// 2. **Cache + stale-while-revalidate** — halaman yang sudah pernah diambil
///    dikembalikan langsung dari memori. Jika umurnya melewati [AppConfig.cacheTtl]
///    hasilnya ditandai `isStale`; provider boleh menampilkan data lama dulu lalu
///    memperbaruinya di latar belakang.
class MockAnnouncementRepository implements AnnouncementRepository {
  MockAnnouncementRepository({
    this.latency = AppConfig.networkLatency,
    this.ttl = AppConfig.cacheTtl,
  });

  final Duration latency;
  final Duration ttl;
  final Map<int, List<Announcement>> _pages = <int, List<Announcement>>{};
  final Map<int, DateTime> _fetchedAt = <int, DateTime>{};

  int networkRequestCount = 0;
  int cacheHitCount = 0;

  @override
  Future<AnnouncementPageResult> fetchPage({
    required int page,
    int pageSize = AppConfig.pageSize,
    bool forceRefresh = false,
  }) async {
    final cached = _pages[page];
    if (!forceRefresh && cached != null) {
      cacheHitCount++;
      PerfCounters.recordCacheHit();
      final fetchedAt = _fetchedAt[page] ?? DateTime.now();
      return AnnouncementPageResult(
        items: cached,
        page: page,
        fetchedAt: fetchedAt,
        fromCache: true,
        isStale: DateTime.now().difference(fetchedAt) > ttl,
        hasMore: (page + 1) * pageSize < seedAnnouncements.length,
      );
    }

    await Future<void>.delayed(latency);
    networkRequestCount++;
    PerfCounters.recordNetworkFetch();

    final start = page * pageSize;
    final end = (start + pageSize).clamp(0, seedAnnouncements.length);
    final items = start >= seedAnnouncements.length
        ? const <Announcement>[]
        : List<Announcement>.unmodifiable(seedAnnouncements.sublist(start, end));

    _pages[page] = items;
    _fetchedAt[page] = DateTime.now();

    return AnnouncementPageResult(
      items: items,
      page: page,
      fetchedAt: _fetchedAt[page]!,
      fromCache: false,
      isStale: false,
      hasMore: end < seedAnnouncements.length,
    );
  }

  @override
  Future<void> clearCache() async {
    _pages.clear();
    _fetchedAt.clear();
  }

  @override
  void dispose() {
    _pages.clear();
    _fetchedAt.clear();
  }
}
