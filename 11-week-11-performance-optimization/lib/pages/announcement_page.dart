import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../data/announcements.dart';
import '../perf/perf_counters.dart';

/// Halaman detail dengan gambar besar yang di-decode sesuai lebar layar.
class AnnouncementPage extends StatelessWidget {
  const AnnouncementPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) {
    PerfCounters.recordDetailBuild();
    final announcement = announcementById(id);
    if (announcement == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pengumuman')),
        body: const Center(child: Text('Pengumuman tidak ditemukan.')),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * devicePixelRatio).round().clamp(320, 1440);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengumuman')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          RepaintBoundary(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: CachedNetworkImage(
                  imageUrl: announcement.imageUrl,
                  memCacheWidth: cacheWidth,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => const ColoredBox(
                    color: Color(0xFFE8EAF6),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (_, _, _) => const ColoredBox(
                    color: Color(0xFFE8EAF6),
                    child: Center(child: Icon(Icons.image_not_supported)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DetailChip(label: announcement.category),
          const SizedBox(height: 10),
          Text(
            announcement.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _formatDate(announcement.publishedAt),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Text(announcement.body, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            'Informasi ini disimpan pada cache lokal. Tarik daftar pengumuman '
            'untuk memperbarui data.',
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime value) {
    const months = <String>[
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label, style: Theme.of(context).textTheme.labelMedium),
      ),
    );
  }
}
