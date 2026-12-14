import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/announcement_repository.dart';
import '../data/announcements.dart';

final announcementRepositoryProvider = Provider<AnnouncementRepository>((ref) {
  final repository = MockAnnouncementRepository();
  ref.onDispose(repository.dispose);
  return repository;
});

/// State immutable satu feed pengumuman.
class AnnouncementFeed {
  const AnnouncementFeed({
    required this.items,
    required this.hasMore,
    required this.isLoadingMore,
    required this.isStale,
    required this.lastUpdated,
  });

  final List<Announcement> items;
  final bool hasMore;
  final bool isLoadingMore;
  final bool isStale;
  final DateTime lastUpdated;

  AnnouncementFeed copyWith({
    List<Announcement>? items,
    bool? hasMore,
    bool? isLoadingMore,
    bool? isStale,
    DateTime? lastUpdated,
  }) {
    return AnnouncementFeed(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isStale: isStale ?? this.isStale,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

final announcementFeedProvider =
    AsyncNotifierProvider<AnnouncementFeedNotifier, AnnouncementFeed>(
      AnnouncementFeedNotifier.new,
    );

class AnnouncementFeedNotifier extends AsyncNotifier<AnnouncementFeed> {
  int _page = 0;
  bool _loadMoreInFlight = false;

  @override
  Future<AnnouncementFeed> build() async {
    final repository = ref.watch(announcementRepositoryProvider);
    _page = 0;
    final result = await repository.fetchPage(page: 0);
    final feed = AnnouncementFeed(
      items: result.items,
      hasMore: result.hasMore,
      isLoadingMore: false,
      isStale: result.isStale,
      lastUpdated: result.fetchedAt,
    );

    // Stale-while-revalidate: data lama langsung tampil, pembaruan berjalan
    // di latar belakang tanpa menahan frame pertama.
    if (result.isStale) {
      unawaited(_revalidateFirstPage(repository));
    }
    return feed;
  }

  Future<void> _revalidateFirstPage(AnnouncementRepository repository) async {
    try {
      final result = await repository.fetchPage(page: 0, forceRefresh: true);
      if (!ref.mounted) return;
      final current = state.value;
      if (current == null) return;
      final tail = current.items.skip(result.items.length);
      state = AsyncData(
        current.copyWith(
          items: List<Announcement>.unmodifiable(<Announcement>[
            ...result.items,
            ...tail,
          ]),
          isStale: false,
          lastUpdated: result.fetchedAt,
        ),
      );
    } catch (_) {
      // Gagal revalidate tidak boleh menghapus data yang sudah tampil.
    }
  }

  Future<void> refresh() async {
    final repository = ref.read(announcementRepositoryProvider);
    final current = state.value;

    // Stale-while-revalidate: tampilkan cache lebih dulu (instan), lalu
    // ambil versi baru dari jaringan. Baseline justru menghapus cache dulu.
    final cached = await repository.fetchPage(page: 0);
    if (current != null && cached.fromCache) {
      state = AsyncData(
        current.copyWith(
          isStale: cached.isStale,
          lastUpdated: cached.fetchedAt,
        ),
      );
    }

    _page = 0;
    final result = await repository.fetchPage(page: 0, forceRefresh: true);
    final tail = current == null
        ? const <Announcement>[]
        : current.items.skip(result.items.length).toList(growable: false);
    state = AsyncData(
      AnnouncementFeed(
        items: List<Announcement>.unmodifiable(<Announcement>[
          ...result.items,
          ...tail,
        ]),
        hasMore: result.hasMore || tail.isNotEmpty,
        isLoadingMore: false,
        isStale: false,
        lastUpdated: result.fetchedAt,
      ),
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || _loadMoreInFlight) return;

    _loadMoreInFlight = true;
    state = AsyncData(current.copyWith(isLoadingMore: true));

    try {
      final repository = ref.read(announcementRepositoryProvider);
      final nextPage = _page + 1;
      final result = await repository.fetchPage(page: nextPage);
      final merged = List<Announcement>.unmodifiable(<Announcement>[
        ...current.items,
        ...result.items,
      ]);
      _page = nextPage;
      state = AsyncData(
        current.copyWith(
          items: merged,
          hasMore: result.hasMore,
          isLoadingMore: false,
          isStale: result.isStale,
          lastUpdated: result.fetchedAt,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
      rethrow;
    } finally {
      _loadMoreInFlight = false;
    }
  }
}

/// Selector: hanya jumlah item yang berubah ketika item baru ditambahkan,
/// sehingga badge tidak ikut rebuild saat state loading berubah.
final announcementCountProvider = Provider<int>((ref) {
  return ref.watch(
    announcementFeedProvider.select(
      (feed) => feed.value?.items.length ?? 0,
    ),
  );
});
