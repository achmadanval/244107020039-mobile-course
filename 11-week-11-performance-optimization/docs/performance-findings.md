# Performance Findings — Campus Notify

Dokumen ini mencatat hasil **Langkah 1–2** praktikum: baseline profiling dan
identifikasi masalah. Metrik `after` dibahas di
[`performance-report.md`](performance-report.md).

---

## 1. Metode Profiling

| Item | Nilai |
|---|---|
| Device | Android Emulator Pixel 6, API 34, x86_64 (headless, `-gpu swiftshader_indirect`) |
| Build | `flutter drive --profile` |
| Alat ukur | `SchedulerBinding.addTimingsCallback` (UI build + Raster), `IntegrationTestWidgetsFlutterBinding.watchPerformance`, `ProcessInfo.currentRss` |
| Data mentah | `benchmark-results/before.json`, `benchmark-results/after.json` |
| Visualisasi | `screenshots/before-profile.png`, `screenshots/after-profile.png` |

Skenario (sama persis untuk before/after):

1. Buka daftar pengumuman (72 item).
2. Fling/scroll cepat 3 putaran.
3. Kembali ke atas, buka detail item pertama, lalu kembali.
4. Pull-to-refresh.
5. Navigasi detail ↔ daftar 5× untuk observasi memori.

Baseline dijalankan dengan `--dart-define=LEGACY_UI=true`, optimized dengan
build default. Keduanya memakai repository mock, gambar lokal 1600×900 dari
host (`http://10.0.2.2:8765`), dan durasi animasi yang sama.

> Catatan: emulator berjalan headless sehingga UI DevTools tidak bisa
> ditangkap layar. Flame chart dirender dari data `FrameTiming` mentah yang
> sama dengan yang dibaca DevTools. Sumber data dicantumkan di gambar.

---

## 2. Ringkasan Temuan

| # | Masalah | Gejala di baseline | Akar masalah | Optimasi |
|---|---|---|---|---|
| 1 | Widget rebuild berlebih | Tile dibangun ulang terus-menerus; build time naik | `setState` jam menempel di halaman induk; `ref.watch` seluruh state | Isolasi `_LiveClock`; `ref.watch(...select(...))`; ekstraksi widget `const` |
| 2 | Gambar besar tidak di-resize | Raster thread tinggi, frame kuning/merah saat scroll | `Image.network` 1600×900 di-decode penuh untuk thumbnail 104×84 | `CachedNetworkImage` + `memCacheWidth/Height` |
| 3 | List tidak memakai builder | Layout awal lambat, seluruh 72 kartu dibangun | `ListView(children: [...])` | `ListView.builder` + pagination 12 item |
| 4 | Request API berulang tanpa cache | Refresh memicu 6 request; data hilang saat rebuild | Repository tidak menyimpan halaman; refresh menghapus cache | Cache per halaman + stale-while-revalidate |
| 5 | Memori naik saat navigasi | Cache gambar resolusi penuh menumpuk; controller/timer berpotensi tertinggal | Decode tanpa batas + tidak ada `dispose()` terpusat | Batasi decode; `dispose()` controller/listener/timer |

---

## 3. Detail Temuan

### Temuan 1 — Widget rebuild berlebih

**Bukti kode (baseline)** — `lib/pages/legacy_home_page.dart`:

```dart
_clock = Timer.periodic(const Duration(seconds: 1), (_) {
  if (mounted) setState(() => _now = DateTime.now());
});
```

`setState` berada di `_LegacyHomePageState`, sehingga setiap detik seluruh
`ListView` dan 72 `_LegacyTile` ikut dibangun ulang. Ditambah
`ref.watch(legacyFeedProvider)` dan `ref.watch(fcmTokenProvider)` yang membaca
seluruh state, tidak ada pemisahan rebuild.

**Perbaikan**:

- Jam dipindah ke `_LiveClock` (StatefulWidget terpisah) sehingga hanya teks jam
  yang rebuild.
- Badge jumlah item memakai `announcementCountProvider` yang dibangun dari
  `ref.watch(announcementFeedProvider.select((feed) => feed.value?.items.length))`.
- Header, footer, category chip, skeleton, dan placeholder dijadikan widget
  `const` terpisah.

**Bukti kuantitatif** — counter `PerfCounters` (lihat tabel hasil di laporan):
jumlah `tile_builds` baseline jauh lebih tinggi daripada optimized meski
skenario dan durasinya sama.

---

### Temuan 2 — Gambar besar tidak di-resize

**Bukti kode (baseline)**:

```dart
SizedBox(
  width: 104,
  height: 84,
  child: Image.network(item.imageUrl, fit: BoxFit.cover),
)
```

Gambar sumber 1600×900 (± 1,44 MP) di-decode penuh untuk area 104×84
(± 8,7 KP). Pada 72 item, ini membebani **Raster Thread** dan memory image
cache. Di Flame Chart baseline, bar raster lebih tebal/tinggi dibanding after.

**Perbaikan**:

```dart
CachedNetworkImage(
  imageUrl: item.imageUrl,
  memCacheWidth: cacheWidth,   // 104 * devicePixelRatio
  memCacheHeight: cacheHeight, // 84  * devicePixelRatio
  fit: BoxFit.cover,
)
```

`memCacheWidth/Height` membuat engine men-decode ke ukuran yang mendekati
kebutuhan layar, bukan resolusi asli. Halaman detail memakai batas lebar layar
(`clamp(320, 1440)`).

---

### Temuan 3 — List tidak memakai builder

**Bukti kode (baseline)**:

```dart
ListView(
  children: <Widget>[
    for (final item in items) _LegacyTile(item: item),
  ],
)
```

Semua 72 item dibangun dan di-layout pada frame pertama. Ini terlihat sebagai
build time awal yang panjang dan banyak tile build sebelum pengguna scroll.

**Perbaikan**:

```dart
ListView.builder(
  itemCount: feed.items.length + 2,
  itemBuilder: (context, index) { ... },
)
```

Hanya item di viewport (+ cache extent) yang dibangun. Pagination 12 item
membatasi jumlah data yang dipegang UI pada satu waktu.

---

### Temuan 4 — Request API berulang tanpa cache

**Bukti kode (baseline)** — `legacyFeedProvider` mengambil 6 halaman setiap
kali provider dibangun; `_refresh()` menghapus cache repository terlebih dulu:

```dart
Future<void> _refresh() async {
  await ref.read(announcementRepositoryProvider).clearCache();
  ref.invalidate(legacyFeedProvider);
  await ref.read(legacyFeedProvider.future);
}
```

Akibatnya pull-to-refresh = 6 request jaringan berurutan (6 × 180 ms latency).

**Perbaikan** — `MockAnnouncementRepository` menyimpan `_pages` + `_fetchedAt`.
`fetchPage` mengembalikan cache bila ada; jika umur > TTL, hasil ditandai
`isStale` dan provider menjalankan revalidate di latar belakang
(stale-while-revalidate). Refresh hanya meminta ulang halaman pertama.

Bukti: counter `network_fetches` dan `cache_hits` pada JSON benchmark.

---

### Temuan 5 — Memori saat navigasi berulang

Baseline men-decode gambar resolusi penuh dan menyimpannya di image cache;
setelah 5× navigasi detail ↔ daftar, RSS cenderung naik lebih besar. Selain itu
listener scroll dan timer adalah objek yang harus dilepas.

**Perbaikan**:

```dart
@override
void dispose() {
  _scrollController
    ..removeListener(_onScroll)
    ..dispose();
  super.dispose();
}
```

`_LiveClock.dispose()` membatalkan `Timer.periodic`. `_LiveClock` dipisah agar
tidak ada state timer di halaman induk. RSS sebelum/sesudah dicatat di JSON
(`memory.rss_delta_bytes`).

---

## 4. Prioritas Perbaikan

| Prioritas | Masalah | Dampak | Biaya implementasi |
|---|---|---|---|
| P0 | `ListView.builder` + pagination | Besar (build + layout) | Sedang |
| P0 | Resize image | Besar (raster + memori) | Rendah |
| P1 | Isolasi rebuild + `select` | Sedang–besar (UI thread) | Rendah |
| P1 | Repository cache + SWR | Sedang (jaringan + data) | Sedang |
| P2 | `RepaintBoundary` | Kecil–sedang (repaint) | Rendah |
| P2 | `dispose()` audit | Mencegah regresi memori | Rendah |

---

## 5. Catatan Metodologi

- Kedua run memakai build **profile**, bukan debug, agar angka mendekati
  produksi.
- Skenario dijalankan oleh integration test yang sama; tidak ada interaksi
  manual yang berbeda antar-run.
- Jumlah frame tiap run bisa berbeda karena fling dan refresh berjalan secara
  real-time; karena itu yang dibandingkan adalah **rata-rata, P90, build time,
  raster time, dan counter perilaku**, bukan total durasi mentah atau jumlah
  frame jank.
- Emulator memakai software rendering (SwiftShader). Angka absolut lebih tinggi
  dari perangkat fisik, tetapi perbandingan before/after tetap valid karena
  lingkungan dan skenario identik.
