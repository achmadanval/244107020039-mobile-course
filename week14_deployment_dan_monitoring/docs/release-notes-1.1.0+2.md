# Release Notes — 1.1.0+2 (Kandidat Beta)

Tanggal: 2026-12-08
Status: **kandidat beta, sudah diuji di satu perangkat fisik; belum diunggah ke
Play Console/App Distribution**
Commit dasar: `6cb0ce199faa12a98f4b9d6543555e55af02ac7f`
Perubahan kandidat: belum di-commit (menunggu review)

## Baru

- Layar **Telemetry & beta** untuk evaluasi build beta.
- Event Analytics non-sensitif `beta_feedback_sent` dengan parameter
  `screen_name`.
- Integrasi `firebase_core`, `firebase_crashlytics`, `firebase_analytics`.
- Handler error global `FlutterError.onError` dan
  `PlatformDispatcher.instance.onError` (aktif jika Firebase siap).
- `sanitizeLog()` untuk menyamarkan email, token, API key, UUID, hash, dan query
  URL sebelum log dipakai di laporan/AI.
- Mode lokal (fallback) ketika Firebase belum dikonfigurasi.

## Perbaikan

- **P0 navigasi:** tombol Telemetry sebelumnya memakai `Navigator.of(context)`
  dari context di atas `MaterialApp`, sehingga tidak membuka halaman. `home`
  kini dibungkus `Builder`; ditambahkan regression test
  `test/task_app_navigation_test.dart`. Diverifikasi ulang di perangkat fisik.
- **Build:** menonaktifkan Kotlin incremental compilation untuk mengatasi
  kegagalan cache lintas drive (`C:` pub cache vs `D:` project):
  `kotlin.incremental=false` dan `kotlin.compiler.execution.strategy=in-process`.

## Perubahan versi

 - `1.0.0+1` -> `1.1.0+2`.
- `versionName` = `1.1.0`, `versionCode` = `2`.

## Hasil uji perangkat

Perangkat: **realme RMX3760, Android 15 (API 35), serial `0I7391*****1088`**.

| Skenario | Hasil |
|---|---|
| Instalasi `adb install -r app-release.apk` | Success |
| Buka aplikasi | Berhasil, tanpa crash |
| Tambah tugas "Uji perangkat" | Berhasil |
| Simpan dengan judul kosong | "Judul tugas tidak boleh kosong" |
| Buka Telemetry & beta | Berhasil (setelah perbaikan P0) |
| Kirim `beta_feedback_sent` | Event tercatat = 1 (lokal) |
| Kirim error non-fatal | Error tercatat = 1 (lokal) |

## Batasan yang diketahui

1. Firebase belum dikonfigurasi; event/error **belum** masuk dashboard dan hanya
   tercatat di mode lokal. Di perangkat muncul error asli
   `Failed to load FirebaseOptions from resource`.
2. Uji perangkat baru di **satu** perangkat/OS; belum multi-perangkat.
3. Belum diunggah ke Internal testing atau Firebase App Distribution.
4. Release masih memakai **debug signing**; belum layak Play Store.
5. Fatal crash test belum dijalankan (butuh Firebase aktif + build uji khusus).

## Artefak

| Artefak | Ukuran | SHA-256 |
|---|---:|---|
| `app-release.aab` | 47,66 MB | `C1E3BBE242BE1C4B17606951A20580397A9E336AD7229B242BA06DFC98C9A5EA` |
| `app-release.apk` | 47,16 MB | `62656577A524A1E1C201DF2E39683691B8DEC00ED49F45C062C74E7B49B941EC` |

## Catatan instalasi

- Distribusi yang sudah dilakukan: instalasi privat APK via ADB ke perangkat
  fisik.
- AAB belum diunggah ke Play Console **Internal testing**.
- APK dapat dipakai untuk distribusi privat yang disetujui pengajar.
- Jangan bagikan artefak secara publik.
- Tester tidak boleh diminta mengirim kredensial/data pribadi.
