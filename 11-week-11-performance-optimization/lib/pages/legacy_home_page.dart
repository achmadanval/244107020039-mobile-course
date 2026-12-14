import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../data/announcements.dart';
import '../perf/perf_counters.dart';
import '../providers/announcements_provider.dart';
import '../providers/push_providers.dart';
import '../routes.dart';

/// **Baseline** — implementasi sengaja dibuat seperti kode awal praktikum:
///
/// * `ListView(children: ...)` membangun seluruh 72 item sekaligus.
/// * `Image.network` tanpa `cacheWidth/Height` men-decode gambar 1600x900
///   untuk thumbnail 104x84.
/// * Tidak ada pagination dan cache halaman.
/// * Jam `setState` menempel di halaman induk sehingga seluruh daftar ikut
///   dibangun ulang setiap detik.
/// * `ref.watch` membaca seluruh state feed.
///
/// Halaman ini hanya aktif lewat `--dart-define=LEGACY_UI=true` dan dipakai
/// sebagai pembanding pada laporan performa.
final legacyFeedProvider = FutureProvider<List<Announcement>>((ref) async {
  final repository = ref.watch(announcementRepositoryProvider);
  final pageCount = (AppConfig.totalItems / AppConfig.pageSize).ceil();
  final items = <Announcement>[];
  for (var page = 0; page < pageCount; page++) {
    final result = await repository.fetchPage(page: page);
    items.addAll(result.items);
  }
  return List<Announcement>.unmodifiable(items);
});

class LegacyHomePage extends ConsumerStatefulWidget {
  const LegacyHomePage({super.key});

  @override
  ConsumerState<LegacyHomePage> createState() => _LegacyHomePageState();
}

class _LegacyHomePageState extends ConsumerState<LegacyHomePage> {
  late final Timer _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Anti-pattern baseline: setState di halaman induk membuat seluruh
    // ListView dan 72 kartu ikut rebuild setiap detik.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    await ref.read(announcementRepositoryProvider).clearCache();
    ref.invalidate(legacyFeedProvider);
    await ref.read(legacyFeedProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordHomeBuild();
    final feed = ref.watch(legacyFeedProvider);
    final fcmToken = ref.watch(fcmTokenProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus Notify (Baseline)'),
        actions: <Widget>[
          Center(
            child: Text(
              '${_now.hour.toString().padLeft(2, '0')}:'
              '${_now.minute.toString().padLeft(2, '0')}:'
              '${_now.second.toString().padLeft(2, '0')}',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: feed.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              const SizedBox(height: 80),
              Text('Gagal memuat: $error', textAlign: TextAlign.center),
            ],
          ),
          data: (items) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: <Widget>[
              Text(
                'Pengumuman',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                fcmToken == null
                    ? 'Mode baseline • 72 item dibangun sekaligus'
                    : 'Mode baseline • token ${fcmToken.substring(0, 8)}...',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              for (final item in items) _LegacyTile(item: item),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegacyTile extends StatelessWidget {
  const _LegacyTile({required this.item});

  final Announcement item;

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordTileBuild();
    PerfCounters.recordImageBuild();
    return Card(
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
              // Baseline: resolusi penuh 1600x900 di-decode untuk kotak
              // 104x84. Inilah sumber beban Raster Thread.
              SizedBox(
                width: 104,
                height: 84,
                child: Image.network(
                  item.imageUrl,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return const ColoredBox(
                      color: Color(0xFFE8EAF6),
                      child: Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: Color(0xFFE8EAF6),
                    child: Center(child: Icon(Icons.image_not_supported)),
                  ),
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
                    Text(
                      item.category,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
