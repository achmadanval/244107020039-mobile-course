/// Konfigurasi global yang bisa diubah lewat `--dart-define`.
///
/// Nilai bawaan adalah konfigurasi aplikasi normal. Saat praktikum performa,
/// aplikasi bisa dijalankan dalam mode benchmark atau mode UI lama (baseline)
/// tanpa mengubah kode:
///
/// ```sh
/// flutter drive --profile \
///   --dart-define=BENCHMARK=true \
///   --dart-define=LEGACY_UI=true \
///   --dart-define=IMAGE_BASE_URL=http://10.0.2.2:8765 \
///   --target=integration_test/performance_test.dart \
///   --driver=test_driver/integration_test.dart
/// ```
class AppConfig {
  const AppConfig._();

  /// Mode benchmark: melewati login/Firebase dan memakai router sederhana.
  static const bool benchmarkMode = bool.fromEnvironment('BENCHMARK');

  /// Memakai implementasi lama yang sengaja belum dioptimasi (baseline).
  static const bool legacyUi = bool.fromEnvironment('LEGACY_UI');

  /// Base URL gambar. Untuk emulator Android, host laptop adalah 10.0.2.2.
  /// Default memakai Picsum supaya aplikasi tetap bisa dicoba tanpa server.
  static const String imageBaseUrl = String.fromEnvironment(
    'IMAGE_BASE_URL',
    defaultValue: 'https://picsum.photos',
  );

  /// Jumlah item per halaman (pagination).
  static const int pageSize = 12;

  /// Total pengumuman mock yang tersedia di repository.
  static const int totalItems = 72;

  /// Jeda simulasi jaringan repository.
  static const Duration networkLatency = Duration(milliseconds: 180);

  /// Batas umur cache halaman sebelum dianggap stale.
  static const Duration cacheTtl = Duration(seconds: 30);

  static bool get usesPicsum => imageBaseUrl.contains('picsum.photos');

  /// URL gambar deterministik, sehingga cache CDN tidak acak.
  static String imageUrlFor(int index) {
    if (usesPicsum) {
      return 'https://picsum.photos/seed/campus-notify-$index/1600/900';
    }
    return '$imageBaseUrl/feed/${index % 12}.jpg';
  }
}
