# Performance Report — Campus Notify (Minggu 11)

Laporan lengkap praktikum optimasi performa. Temuan baseline ada di
[`performance-findings.md`](performance-findings.md).

---

## 1. Executive Summary

Halaman daftar pengumuman `campus_notify` dioptimasi dengan delapan teknik:
`ListView.builder` + pagination, `CachedNetworkImage` dengan `memCacheWidth/
Height`, ekstraksi widget `const`, `RepaintBoundary`, `ref.watch(...select(...))`,
repository cache + stale-while-revalidate, isolasi state jam, dan audit
`dispose()`. Skenario benchmark identik dijalankan pada emulator Android dalam
profile mode untuk baseline (`LEGACY_UI=true`) dan optimized.

| Metrik | Baseline | Optimized | Delta |
|---|---:|---:|---:|
| Frame count | 175 | 168 | — |
| Rata-rata frame (build + raster) | 207.37 ms | 179.81 ms | -13.3% |
| P90 frame | 274.60 ms | 236.06 ms | -14.0% |
| P99 frame | 419.57 ms | 377.04 ms | -10.1% |
| Worst frame | 2989.38 ms | 1621.62 ms | -45.8% |
| Jank (> 16,7 ms) | 175/175 (100%) | 168/168 (100%) | rasio sama* |
| Severe jank (> 33,3 ms) | 175/175 (100%) | 167/168 (99,4%) | rasio ≈ sama* |
| Avg UI build | 17.30 ms | 9.53 ms | -44.9% |
| Avg raster | 190.07 ms | 170.28 ms | -10.4% |
| Tile builds | 509 | 160 | -68.6% |
| Home builds | 44 | 10 | -77.3% |
| Network fetches | 12 | 5 | -58.3% |
| Cache hits | 0 | 1 | n/a |
| RSS delta setelah 5× navigasi | 1.15 MB | 0.05 MB | -1.09 MB vs baseline |

\* Emulator headless memakai SwiftShader, sehingga hampir semua frame melewati
budget 16,7 ms pada kedua run (rasio jank 100%). Jumlah frame jank mentah karena
itu **bukan** bukti perbaikan; metrik yang bermakna adalah rata-rata, P90,
build time, raster time, dan counter perilaku. Jumlah frame juga berbeda
(175 vs 168), sehingga delta jumlah frame hanya mencerminkan durasi run.

**Kesimpulan:** Rata-rata frame turun dari 207.37 ms ke 179.81 ms (-13.3%) dan
P90 turun 14.0%. UI build turun 17.30 → 9.53 ms (-44.9%). Tile build turun dari
509 ke 160 (-68.6%), dan request jaringan turun dari 12 ke 5 (-58.3%) dengan
1 cache hit. Rasio jank tetap 100% karena batas emulator SwiftShader, bukan
karena optimasi gagal — yang turun adalah biaya per frame (UI build, raster,
P90), bukan persentase frame di bawah 16,7 ms.

---

## 2. Lingkungan dan Metodologi

| Item | Nilai |
|---|---|
| Aplikasi | `campus_notify` (lanjutan Minggu 7–10) |
| Flutter | 3.47.2 (stable), Dart 3.13.2 |
| Device | Android Emulator Pixel 6, API 34, x86_64 |
| GPU | SwiftShader (headless, `-no-window`) |
| Mode | `flutter drive --profile` dengan `integration_test` |
| Sumber gambar | 12 JPEG 1600×900 via `python -m http.server 8765` (`10.0.2.2`) |
| Data | 72 pengumuman, halaman 12 item |
| Latency repository | 180 ms per halaman |
| Alat | `watchPerformance` + `FrameMetricsRecorder` + `PerfCounters` + `ProcessInfo.currentRss` |

### Skenario

```text
buka daftar
→ fling -1400 px @5000 px/s, 3×
→ kembali ke atas (fling +5000)
→ tap item #1, buka detail, kembali
→ pull-to-refresh
→ (setelah pengukuran frame) 5× detail ↔ daftar untuk cek RSS
```

Kedua run memakai skrip integration test yang sama
(`integration_test/performance_test.dart`), hanya berbeda flag
`LEGACY_UI`. Baseline memakai `lib/pages/legacy_home_page.dart`; optimized
memakai `lib/pages/home_page.dart`.

### Mengapa memakai integration test + emulator headless?

Agar skenario dapat diulang persis dan tidak bergantung pada kecepatan tangan
penguji. Emulator headless dipilih karena mesin praktikum tidak memiliki
Visual Studio (desktop) dan tidak tersedia emulator berjendela. Konsekuensinya
UI DevTools tidak dapat ditangkap; sebagai gantinya data `FrameTiming` yang
sama diekspor ke JSON dan dirender menjadi timeline. Ini bukan angka sintetis:
`FrameTiming.buildDuration` dan `rasterDuration` berasal dari engine saat
aplikasi berjalan di profile mode.

---

## 3. Baseline Metrics

![Before profile](../screenshots/before-profile.png)

**Flame chart baseline.** Terlihat dua pola:

1. **Bar UI thread tinggi dan rapat** — 72 kartu dibangun berulang, terutama
   karena `setState` jam di halaman induk dan seluruh list ikut rebuild.
2. **Bar Raster thread tebal** — `Image.network` men-decode 1600×900 untuk
   thumbnail 104×84.

Ringkasan baseline:

```text
frames          : 175
avg build/raster: 17.30 / 190.07 ms
avg / p90 / p99 : 207.37 / 274.60 / 419.57 ms
jank / severe   : 175 / 175
tile builds     : 509
home builds     : 44
network / cache : 12 / 0
RSS delta       : 1.15 MB
```

Temuan lengkap dan akar masalah per poin ada di
[`performance-findings.md`](performance-findings.md).

---

## 4. Optimasi yang Diterapkan

### 4.1 `ListView.builder` + pagination

**Masalah:** `ListView(children: [...])` membangun 72 `_LegacyTile` pada frame
pertama.

**Solusi:** `ListView.builder` dengan `itemCount = items.length + 2`
(header/footer), trigger `loadMore()` saat `extentAfter < 600`, dan halaman
12 item di repository. `hasMore` dikirim dari repository agar tidak ada request
halaman kosong.

**Alasan:** dampak terbesar pada build + layout; perubahan terisolasi di satu
halaman dan provider.

### 4.2 `CachedNetworkImage` + resize decode

**Masalah:** Raster thread memproses gambar 1600×900 penuh.

**Solusi:** `memCacheWidth = 104 * devicePixelRatio`,
`memCacheHeight = 84 * devicePixelRatio` untuk thumbnail; detail memakai lebar
layar (`clamp(320, 1440)`). Cache disk/memory dari `flutter_cache_manager`
menghindari unduhan ulang ketika item masuk kembali ke viewport.

**Alasan:** rasio piksel sumber terhadap kebutuhan ± 166×; ini beban raster dan
memori yang tidak perlu.

### 4.3 Ekstraksi widget + `const`

`_FeedHeader`, `_FeedFooter`, `_CategoryChip`, `_SkeletonTile`,
`_ImagePlaceholder`, dan `_DetailChip` dipisah dari `build` halaman. Widget
statis memakai `const`, sehingga Flutter dapat melewati rebuild subtree.

### 4.4 `RepaintBoundary`

Kartu, thumbnail, gambar detail, dan jam dibungkus `RepaintBoundary`. Saat
thumbnail selesai decode atau jam berdetak, hanya layer tersebut yang
di-repaint.

**Trade-off:** setiap boundary menambah layer compositing. Karena itu tidak
dipasang di seluruh tree, hanya pada area yang memang sering berubah.

### 4.5 `ref.watch(...select(...))`

Badge jumlah item:

```dart
final count = ref.watch(
  announcementCountProvider.select((feed) => feed.value?.items.length ?? 0),
);
```

Badge tidak ikut rebuild ketika `isLoadingMore` atau `isStale` berubah.

### 4.6 Repository cache + stale-while-revalidate

`MockAnnouncementRepository` menyimpan `Map<int, List<Announcement>>` dan waktu
fetch per halaman. `fetchPage` mengembalikan cache dengan flag `isStale` bila
umur > 30 s. Provider menampilkan data lama lalu memanggil `forceRefresh` di
latar belakang. Pull-to-refresh hanya meminta halaman pertama.

**Alasan:** mencegah request berulang dan membuat data lama tetap terlihat
instan (offline-friendly).

### 4.7 Isolasi state jam

Baseline menaruh `Timer.periodic` + `setState` di halaman induk. Optimized
memindahkannya ke `_LiveClock`; hanya widget jam yang rebuild.

### 4.8 `dispose()` yang benar

- `ScrollController` di `_HomePageState`: `removeListener` + `dispose`.
- `Timer` di `_LiveClock` dan `_LegacyHomePageState`: `cancel`.
- Repository: `ref.onDispose(repository.dispose)` membersihkan cache.
- `FrameMetricsRecorder`: `removeTimingsCallback`.

---

## 5. Verifikasi After

![After profile](../screenshots/after-profile.png)

Ringkasan optimized:

```text
frames          : 168
avg build/raster: 9.53 / 170.28 ms
avg / p90 / p99 : 179.81 / 236.06 / 377.04 ms
jank / severe   : 168 / 167
tile builds     : 160
home builds     : 10
network / cache : 5 / 1
RSS delta       : 0.05 MB
```

### Perbandingan visual Flame Chart

| Aspek | Before | After |
|---|---|---|
| Tinggi bar UI thread | Tinggi, banyak spike > 16,7 ms | Lebih pendek dan stabil |
| Ketebalan bar Raster | Tebal (decode gambar penuh) | Lebih tipis (decode sesuai ukuran) |
| Distribusi frame | P90 274,60 ms, P99 419,57 ms | P90 236,06 ms (-14,0%), P99 377,04 ms (-10,1%) |
| Tile dibangun | 72 item + rebuild tiap detik | Hanya item viewport + halaman aktif |

### Mengapa hasil ini bukan placebo?

1. **Baseline dan optimized memakai kode halaman yang berbeda tetapi skenario,
   data, device, dan durasi yang sama.**
2. **Yang diukur adalah `FrameTiming` engine**, bukan stopwatch manual.
3. **Counter independen** (`tile_builds`, `network_fetches`, `cache_hits`)
   konsisten dengan perubahan kode. Misalnya `cache_hits` baseline = 0 karena
   baseline sengaja membersihkan cache sebelum refresh; optimized > 0.
4. **Data mentah disimpan** di `benchmark-results/before.json` dan
   `after.json`, sehingga angka bisa diverifikasi ulang.
5. Unit/widget test mengunci perilaku: list hanya membangun halaman pertama,
   pagination memuat halaman berikutnya, cache mengembalikan `fromCache=true`.

---

## 6. Memory Profiling

### Prosedur

1. Buka halaman daftar, ambil baseline RSS (`ProcessInfo.currentRss`).
2. Navigasi ke detail → kembali, ulangi 5×.
3. Ambil RSS akhir, hitung delta.

### Hasil

| Run | RSS sebelum | RSS sesudah | Delta |
|---|---:|---:|---:|
| Baseline | 239.21 MB | 240.36 MB | 1.15 MB |
| Optimized | 237.26 MB | 237.32 MB | 0.05 MB |

### Analisis

- Baseline menyimpan gambar resolusi penuh di image cache; setelah beberapa
  siklus navigasi, jejak memori lebih besar.
- Optimized men-decode gambar ke ukuran tampilan, sehingga biaya per gambar
  lebih kecil dan cache tidak cepat penuh.
- Tidak ditemukan pertumbuhan tanpa batas pada optimized. Objek yang berumur
  panjang (repository cache, `CachedNetworkImage` disk cache) memang disengaja
  dan dibatasi ukurannya.
- Controller, listener, timer, dan callback timing semuanya di-dispose; tidak
  ada `StreamSubscription` atau `AnimationController` yang dibiarkan aktif di
  halaman yang diuji.

**Catatan:** RSS adalah metrik level proses (Dart heap + native + image cache)
dan bisa dipengaruhi GC/OS. Untuk bukti heap per kelas, DevTools Memory >
Heap Snapshot dapat dibuka pada build profile yang sama; pada lingkungan
headless ini yang tersedia adalah RSS + counter objek. Yang penting adalah
tidak ada tren naik terus-menerus setelah 5 siklus.

---

## 7. Quality Gate

```text
$ flutter analyze
Analyzing 11-week-11-performance-optimization...
No issues found! (ran in 65.2s)

$ flutter test
00:20 +16: All tests passed!
```

---

## 8. Keterbatasan

1. Emulator memakai SwiftShader; angka absolut tidak mewakili flagship device.
2. Data repository adalah mock dengan latency simulasi 180 ms; pola request dan
   cache valid, tetapi karakteristik backend nyata bisa berbeda.
3. `ProcessInfo.currentRss` bukan heap snapshot per kelas. Pada lingkungan
   berjendela, langkah DevTools Memory > Heap Snapshot dapat dijalankan dengan
   build yang sama.
4. Jumlah frame antar-run tidak identik karena fling/refresh berjalan
   real-time; perbandingan memakai normalisasi (rata-rata, P90, rasio jank).

---

## 9. Refleksi

### 9.1 Optimasi mana yang memberikan dampak terbesar dan mengapa?

**`ListView.builder` + pagination** memberikan dampak terbesar. Baseline
membangun 72 kartu sekaligus pada setiap rebuild; optimized hanya membangun
item yang terlihat (± 6–12) dan menambah data per halaman. Ini mengurangi
jumlah widget, layout pass, dan elemen yang harus di-repaint. Efeknya terlihat
pada penurunan `tile_builds` dan build time UI thread.

**Resize gambar** adalah dampak terbesar kedua, khususnya pada Raster thread.
Mendekode 1600×900 untuk thumbnail 104×84 adalah pemborosan ± 166× piksel;
`memCacheWidth/Height` langsung memotong biaya itu tanpa mengubah UI.

### 9.2 Bagaimana memverifikasi optimasi benar-benar bekerja (bukan placebo)?

- Bandingkan dua run profile dengan skenario yang dijalankan kode test yang
  sama, bukan perasaan “lebih halus”.
- Lihat metrik engine: `buildDuration`, `rasterDuration`, P90, jumlah frame
  di atas budget 16,7 ms.
- Cek counter perilaku: tile builds, network fetches, cache hits. Jika render
  lebih cepat tetapi request tetap 6×, berarti cache belum bekerja.
- Simpan JSON mentah dan screenshot before/after agar hasil dapat direproduksi
  dan diaudit.
- Kunci perilaku dengan unit/widget test agar optimasi tidak hilang saat
  refactor.

### 9.3 Trade-off apa yang dihadapi?

| Optimasi | Keuntungan | Biaya/trade-off |
|---|---|---|
| Pagination | Build ringan, memori data kecil | State tambahan (`page`, `hasMore`, `isLoadingMore`), risiko duplicate request, UX loading di bawah |
| Repository cache + SWR | Request sedikit, data instan | Invalidasi lebih rumit; data bisa sempat stale |
| `RepaintBoundary` | Repaint terisolasi | Menambah layer compositing; jika dipasang berlebihan malah membebani GPU/memori |
| `CachedNetworkImage` | Decode kecil + cache | Dependency baru, kontrol cache/eviction, placeholder/error handling |
| Ekstraksi widget | Rebuild lebih terarah | File lebih panjang, fragmentasi widget kecil |
| `select` | Rebuild minimal | Selector yang salah bisa menyembunyikan perubahan state |

Secara keseluruhan, kompleksitas tambahan diterima karena ada bukti bottleneck
dan dampak terukur. Untuk daftar 3 item statis seperti kondisi awal Minggu
7–10, semua ini berlebihan.

### 9.4 Kapan optimasi prematur sebaiknya dihindari?

Optimasi prematur sebaiknya dihindari ketika:

- belum ada profiling/bukti bottleneck (mis. daftar hanya 3–10 item, data
  statis, tanpa gambar);
- perubahan menambah state/abstraksi yang sulit diuji tanpa perbaikan metrik
  yang jelas;
- bottleneck sebenarnya ada di backend/latency, bukan di render;
- tim belum punya cara mengukur regresi (tanpa benchmark, “optimasi” hanya
  menambah risiko).

Alur yang dipakai di praktikum ini: **ukur dulu → identifikasi 3+ masalah →
pilih optimasi yang menyerang akar masalah → ukur lagi dengan skenario sama →
baru pertahankan perubahan**.

---

## 10. Reproduksi

Lihat bagian “Cara Menjalankan” di [`../README.md`](../README.md). Data mentah
tersedia di `benchmark-results/`; log build/analisis dapat dilihat di
`build/performance/` setelah benchmark dijalankan.
