import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../data/announcements.dart';
import '../perf/perf_counters.dart';
import '../providers/announcements_provider.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';

/// Halaman daftar yang sudah dioptimasi.
///
/// Teknik yang diterapkan:
/// * `ListView.builder` + pagination (bukan `ListView(children: ...)`).
/// * Widget kecil `const` yang diekstrak di luar `build`.
/// * `RepaintBoundary` per kartu dan per thumbnail.
/// * `CachedNetworkImage` + `memCacheWidth/Height` untuk membatasi decode.
/// * `ref.watch(...select(...))` pada badge jumlah item.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    // Listener dan controller wajib dilepas; jika tidak, objek tetap hidup
    // selama elemen masih direferensikan dan menjadi sumber memory leak.
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 600) {
      ref.read(announcementFeedProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() =>
      ref.read(announcementFeedProvider.notifier).refresh();

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordHomeBuild();
    final feed = ref.watch(announcementFeedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify'),
        actions: <Widget>[
          const _FeedCountBadge(),
          if (!AppConfig.benchmarkMode)
            IconButton(
              tooltip: 'Keluar',
              onPressed: () => ref.read(authStateProvider.notifier).logout(),
              icon: const Icon(Icons.logout),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: feed.when(
          loading: () => const _FeedLoading(),
          error: (error, _) => _FeedError(
            message: error.toString(),
            onRetry: () => ref.invalidate(announcementFeedProvider),
          ),
          data: (data) => _FeedList(
            feed: data,
            controller: _scrollController,
          ),
        ),
      ),
    );
  }
}

/// Badge hanya bergantung pada jumlah item, bukan seluruh state feed.
class _FeedCountBadge extends ConsumerWidget {
  const _FeedCountBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(announcementCountProvider);
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          '$count item',
          style: Theme.of(context).textTheme.labelMedium,
        ),
      ),
    );
  }
}

class _FeedList extends StatelessWidget {
  const _FeedList({required this.feed, required this.controller});

  final AnnouncementFeed feed;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const PageStorageKey<String>('announcement-list'),
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      // header + item + footer
      itemCount: feed.items.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _FeedHeader(
            lastUpdated: feed.lastUpdated,
            isStale: feed.isStale,
          );
        }
        if (index == feed.items.length + 1) {
          return _FeedFooter(
            isLoading: feed.isLoadingMore,
            hasMore: feed.hasMore,
          );
        }
        final item = feed.items[index - 1];
        return _AnnouncementTile(item: item);
      },
    );
  }
}

class _FeedHeader extends StatelessWidget {
  const _FeedHeader({required this.lastUpdated, required this.isStale});

  final DateTime lastUpdated;
  final bool isStale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text('Pengumuman', style: theme.textTheme.titleLarge),
              ),
              const _LiveClock(),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isStale
                ? 'Menampilkan cache, memperbarui di latar belakang...'
                : 'Diperbarui ${_formatTime(lastUpdated)} • tarik untuk refresh',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  static String _formatTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Jam kecil dengan state sendiri.
///
/// Karena timer + `setState` berada di widget terpisah, hanya teks jam yang
/// di-rebuild setiap detik — bukan 72 kartu di bawahnya.
class _LiveClock extends StatefulWidget {
  const _LiveClock();

  @override
  State<_LiveClock> createState() => _LiveClockState();
}

class _LiveClockState extends State<_LiveClock> {
  late final Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.circle,
            size: 8,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(width: 4),
          Text(
            '${_now.hour.toString().padLeft(2, '0')}:'
            '${_now.minute.toString().padLeft(2, '0')}:'
            '${_now.second.toString().padLeft(2, '0')}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({required this.item});

  final Announcement item;

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordTileBuild();
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    // Decode gambar sesuai ukuran layar, bukan resolusi asli 1600x900.
    final cacheWidth = (104 * devicePixelRatio).round();
    final cacheHeight = (84 * devicePixelRatio).round();

    return RepaintBoundary(
      // Kartu punya layer sendiri, sehingga repaint thumbnail tidak memicu
      // repaint seluruh daftar.
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey<String>('announcement-${item.id}'),
          onTap: () => context.push(AppRoute.announcementOf(item.id)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                RepaintBoundary(
                  child: _AnnouncementThumbnail(
                    item: item,
                    cacheWidth: cacheWidth,
                    cacheHeight: cacheHeight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      _CategoryChip(label: item.category),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnnouncementThumbnail extends StatelessWidget {
  const _AnnouncementThumbnail({
    required this.item,
    required this.cacheWidth,
    required this.cacheHeight,
  });

  final Announcement item;
  final int cacheWidth;
  final int cacheHeight;

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordImageBuild();
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 104,
        height: 84,
        child: CachedNetworkImage(
          imageUrl: item.imageUrl,
          memCacheWidth: cacheWidth,
          memCacheHeight: cacheHeight,
          fit: BoxFit.cover,
          fadeInDuration: const Duration(milliseconds: 120),
          placeholder: (_, _) => const _ImagePlaceholder(),
          errorWidget: (_, _, _) => const _ImagePlaceholder(
            icon: Icons.image_not_supported_outlined,
          ),
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.icon = Icons.image_outlined});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(child: Icon(icon, color: Theme.of(context).hintColor)),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class _FeedFooter extends StatelessWidget {
  const _FeedFooter({required this.isLoading, required this.hasMore});

  final bool isLoading;
  final bool hasMore;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (!hasMore) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Text(
            'Semua pengumuman sudah dimuat',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    return const SizedBox(height: 20);
  }
}

class _FeedLoading extends StatelessWidget {
  const _FeedLoading();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: 6,
      itemBuilder: (_, _) => const _SkeletonTile(),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: <Widget>[
            Container(
              width: 104,
              height: 84,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(height: 12, width: double.infinity, color: color),
                  const SizedBox(height: 8),
                  Container(height: 10, width: 160, color: color),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedError extends StatelessWidget {
  const _FeedError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: <Widget>[
        const SizedBox(height: 80),
        const Icon(Icons.cloud_off_outlined, size: 48),
        const SizedBox(height: 12),
        Text(
          'Gagal memuat pengumuman',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 16),
        Center(
          child: FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ),
      ],
    );
  }
}
