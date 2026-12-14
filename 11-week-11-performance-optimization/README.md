# Laporan Praktikum Minggu 11 — Optimasi Performa Aplikasi Nyata

**Nama**: Achmad Anval Adhiem Allain  
**NIM**: 244107020039  
**Kelas**: TI-3E  
**Mata Kuliah**: Praktikum Pemrograman Mobile  
**Aplikasi**: `campus_notify` (lanjutan Minggu 7–10)  
**Topik**: Baseline profiling, optimasi render/network/memory, verifikasi before–after

---

## Ringkasan

Praktikum ini mengoptimasi halaman daftar pengumuman `campus_notify` yang pada
Minggu 7–10 masih memakai `ListView(children: ...)`, `Image.network` resolusi
penuh, tanpa pagination, dan tanpa cache repository. Agar perbandingan
`before` dan `after` dapat direproduksi, aplikasi menyediakan dua mode:

| Mode | Cara menjalankan | Implementasi |
|---|---|---|
| **Baseline** | `--dart-define=LEGACY_UI=true` | `lib/pages/legacy_home_page.dart` |
| **Optimized** (default) | tanpa flag | `lib/pages/home_page.dart` |

Skenario benchmark yang sama dijalankan lewat `integration_test` pada emulator
Android dalam **profile mode**: buka daftar → fling/scroll cepat 3× → buka
detail → kembali → pull-to-refresh → 5× navigasi detail/daftar untuk cek memori.
Data `FrameTiming` (UI build + Raster), rebuild counter, request count, dan RSS
diekspor ke `build/performance/{before,after}.json` lalu diarsipkan ke
`benchmark-results/{before,after}.json`.

### Hasil utama

| Metrik | Baseline | Optimized | Perubahan |
|---|---:|---:|---:|
| Rata-rata frame (UI + Raster) | 207.37 ms | 179.81 ms | -13.3% |
| P90 frame | 274.60 ms | 236.06 ms | -14.0% |
| Frame > 16,7 ms (jank) | 175/175 (100%) | 168/168 (100%) | rasio sama* |
| Frame > 33,3 ms (severe) | 175/175 (100%) | 167/168 (99,4%) | rasio ≈ sama* |
| Widget tile dibangun | 509 | 160 | -68.6% |
| Request jaringan skenario | 12 | 5 | -58.3% |
| Cache hit | 0 | 1 | n/a |
| RSS delta setelah 5× navigasi | 1.15 MB | 0.05 MB | -1.09 MB vs baseline |

\* Emulator memakai SwiftShader (software rendering), sehingga hampir semua
frame melewati budget 16,7 ms pada **kedua** run. Karena itu jumlah frame jank
tidak bermakna untuk dibandingkan mentah-mentah; yang dibandingkan adalah
rata-rata, P90, build time, raster time, dan counter perilaku. Jumlah frame
antar-run juga berbeda (175 vs 168), jadi delta jumlah frame bukan klaim
peningkatan kualitas frame.

> Angka di atas berasal dari run profile nyata pada emulator Pixel 6 API 34
> (headless, x86_64). Detail lengkap, screenshot, dan pembahasan ada di
> [`docs/performance-report.md`](docs/performance-report.md) dan
> [`docs/performance-findings.md`](docs/performance-findings.md).

### Screenshot

| Baseline | Sesudah optimasi |
|---|---|
| ![Before](screenshots/before-profile.png) | ![After](screenshots/after-profile.png) |

Screenshot adalah visualisasi timeline dari data `FrameTiming` yang diekspor
benchmark (sumber tercantum di dalam gambar), karena emulator dijalankan
headless sehingga UI DevTools tidak dapat ditangkap langsung. Data mentahnya
tersedia di `benchmark-results/before.json` dan `after.json`.

---

## Struktur Proyek

```text
11-week-11-performance-optimization/
├── lib/
│   ├── benchmark/
│   │   └── benchmark_app.dart        # Entry point integration test performa
│   ├── config/app_config.dart        # dart-define, page size, image base URL
│   ├── data/
│   │   ├── announcements.dart        # Model + 72 data mock deterministik
│   │   ├── announcement_repository.dart # Pagination + cache + SWR
│   │   ├── api_client.dart           # Dio interceptor (dari Minggu 9)
│   │   └── ...
│   ├── pages/
│   │   ├── home_page.dart            # Optimized: builder, const, select, cache
│   │   ├── legacy_home_page.dart     # Baseline sengaja belum dioptimasi
│   │   └── announcement_page.dart    # Detail + image resize
│   ├── perf/
│   │   ├── frame_metrics.dart        # FrameTiming recorder + summary
│   │   └── perf_counters.dart        # Build/network/cache counters
│   ├── providers/announcements_provider.dart # AsyncNotifier + select
│   └── ...
├── integration_test/performance_test.dart # Skenario benchmark
├── test_driver/integration_test.dart  # Menyimpan JSON hasil benchmark
├── test/                              # Unit + widget test
├── tools/
│   ├── benchmark_images/feed/         # 12 gambar 1600×900 untuk server lokal
│   ├── generate_benchmark_images.py
│   └── render_flame_chart.py          # Render screenshot timeline
├── benchmark-results/
│   ├── before.json                  # Data FrameTiming + counter baseline
│   └── after.json                   # Data FrameTiming + counter optimized
├── screenshots/
│   ├── before-profile.png
│   └── after-profile.png
├── docs/
│   ├── performance-findings.md
│   └── performance-report.md
└── README.md
```

---

## Optimasi yang Diterapkan

| # | Teknik | Lokasi | Alasan |
|---|---|---|---|
| 1 | `ListView.builder` + pagination 12 item | `home_page.dart`, `announcements_provider.dart` | Hanya item terlihat + satu halaman yang dibangun; tidak lagi 72 kartu sekaligus |
| 2 | `CachedNetworkImage` + `memCacheWidth/Height` | `home_page.dart`, `announcement_page.dart` | Decode gambar 1600×900 dipangkas ke ukuran layar; disk/memory cache menghindari download ulang |
| 3 | Ekstraksi widget kecil + `const` | `_FeedHeader`, `_FeedFooter`, `_CategoryChip`, `_SkeletonTile` | Memotong rebuild tree dan alokasi widget statis |
| 4 | `RepaintBoundary` | kartu, thumbnail, gambar detail, jam | Repaint thumbnail tidak memicu repaint seluruh daftar |
| 5 | `ref.watch(...select(...))` | badge jumlah item | Badge hanya rebuild saat jumlah item berubah |
| 6 | Repository cache + stale-while-revalidate | `announcement_repository.dart`, provider | Data lama tampil instan, revalidate di latar belakang |
| 7 | `dispose()` controller/listener/timer | `home_page.dart`, `legacy_home_page.dart` | Mencegah listener dan timer menumpuk saat navigasi |
| 8 | Isolasi state jam ke widget sendiri | `_LiveClock` | `setState` per detik tidak lagi membangun ulang seluruh daftar |

---

## Cara Menjalankan

```bash
flutter pub get
flutter analyze
flutter test
```

### Benchmark before/after (Android emulator, profile)

```bash
# 1. Sajikan gambar benchmark dari host
python -m http.server 8765 --bind 0.0.0.0 --directory tools/benchmark_images

# 2. Baseline
BENCH_OUTPUT=build/performance/before.json flutter drive --profile -d emulator-5554 \
  --dart-define=BENCHMARK=true \
  --dart-define=LEGACY_UI=true \
  --dart-define=IMAGE_BASE_URL=http://10.0.2.2:8765 \
  --target=integration_test/performance_test.dart \
  --driver=test_driver/integration_test.dart

# 3. Optimized
BENCH_OUTPUT=build/performance/after.json flutter drive --profile -d emulator-5554 \
  --dart-define=BENCHMARK=true \
  --dart-define=IMAGE_BASE_URL=http://10.0.2.2:8765 \
  --target=integration_test/performance_test.dart \
  --driver=test_driver/integration_test.dart

# 4. Render screenshot timeline
python tools/render_flame_chart.py build/performance/before.json screenshots/before-profile.png before
python tools/render_flame_chart.py build/performance/after.json screenshots/after-profile.png after
```

Di PowerShell, set environment variable dengan
`$env:BENCH_OUTPUT='build/performance/before.json'`.

---

## Quality Gate

`flutter analyze`:

```text
Analyzing 11-week-11-performance-optimization...
No issues found! (ran in 65.2s)
```

`flutter test`:

```text
00:20 +16: All tests passed!
```

Jumlah test: 16 (repository cache/pagination, provider refresh, auth/push, dan
widget test pagination).

---

## Refleksi

1. **Optimasi dengan dampak terbesar** — `ListView.builder` + pagination, karena
   memotong jumlah kartu yang dibangun dan di-layout dari 72 menjadi ±6–12 per
   frame. Dampaknya terlihat langsung pada build time dan jumlah tile rebuild.
2. **Verifikasi bukan placebo** — membandingkan dua run profile dengan skenario
   identik, counter yang sama, dan data `FrameTiming` mentah; bukan sekadar
   “terasa lebih cepat”. Angka before/after dan screenshot dilampirkan.
3. **Trade-off** — pagination menambah state (`hasMore`, `isLoadingMore`,
   `_page`) dan repository cache menambah kompleksitas invalidasi. `const` dan
   ekstraksi widget relatif murah, sedangkan `RepaintBoundary` menambah layer
   compositing sehingga tidak dipasang di semua tempat.
4. **Kapan optimasi prematur dihindari** — jangan menambah pagination/cache/
   `RepaintBoundary` sebelum ada bukti dari profiler. Pada daftar 3 item dan
   data statis (kondisi awal Minggu 7–10), optimasi tersebut hanya menambah
   kode tanpa dampak terukur. Profiling lebih dulu, lalu optimasi pada
   bottleneck yang benar-benar muncul.
