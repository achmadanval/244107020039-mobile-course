import '../config/app_config.dart';

/// Satu pengumuman kampus.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.publishedAt,
    required this.imageUrl,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime publishedAt;
  final String imageUrl;

  /// Objek gambar hanya dibuat sekali per item, sehingga widget thumbnail
  /// tidak membuat alokasi baru saat daftar di-scroll.
  String get heroTag => 'announcement-image-$id';
}

const _categories = <String>[
  'Akademik',
  'Kemahasiswaan',
  'Beasiswa',
  'Umum',
];

const _titles = <String>[
  'Pembayaran UKT dibuka',
  'Beasiswa prestasi semester genap',
  'Jadwal kuliah berubah',
  'Seminar kerja praktik',
  'Pengisian KRS online',
  'Libur nasional dan cuti bersama',
  'Pendaftaran organisasi mahasiswa',
  'Workshop Flutter untuk pemula',
  'Batas revisi tugas besar',
  'Pengumuman nilai UTS',
  'Lomba hackathon kampus',
  'Program pertukaran mahasiswa',
];

const _bodies = <String>[
  'Batas pembayaran 30 Oktober 2026. Gunakan kanal resmi kampus dan simpan bukti transaksi.',
  'Pendaftaran dibuka sampai 15 November. Berkas persyaratan diunggah melalui portal akademik.',
  'Kelas Mobile pindah ke Ruang A2 jam 13.00. Mohon periksa jadwal terbaru secara berkala.',
  'Pendaftaran peserta dan pengumpulan abstrak dilakukan melalui dosen koordinator mata kuliah.',
  'Pastikan seluruh mata kuliah terisi sebelum batas pengisian. Hubungi dosen PA jika ada kendala.',
  'Seluruh kegiatan perkuliahan dan administrasi diliburkan. Layanan daring tetap tersedia.',
  'Open recruitment organisasi mahasiswa tingkat fakultas dibuka untuk seluruh angkatan.',
  'Workshop membahas dasar Flutter, state management, dan praktik membangun aplikasi mobile.',
  'Revisi dikumpulkan dalam format PDF melalui LMS paling lambat pukul 23.59 WIB.',
  'Nilai dapat dilihat pada portal akademik. Periode sanggah dibuka selama tiga hari kerja.',
  'Tim terbaik akan mewakili kampus pada kompetisi nasional bulan depan.',
  'Kuota terbatas untuk 20 mahasiswa dengan IPK minimal 3.25 dan kemampuan bahasa Inggris.',
];

/// Data mock dengan 72 item supaya perilaku list panjang dan pagination terukur.
final List<Announcement> seedAnnouncements = List<Announcement>.unmodifiable(
  List<Announcement>.generate(AppConfig.totalItems, (index) {
    final id = '${index + 1}';
    return Announcement(
      id: id,
      title: '${_titles[index % _titles.length]} #${index + 1}',
      body: _bodies[index % _bodies.length],
      category: _categories[index % _categories.length],
      publishedAt: DateTime(2026, 10, 1).add(Duration(days: index)),
      imageUrl: AppConfig.imageUrlFor(index),
    );
  }),
);

Announcement? announcementById(String id) {
  final number = int.tryParse(id);
  if (number == null || number < 1 || number > seedAnnouncements.length) {
    return null;
  }
  return seedAnnouncements[number - 1];
}
