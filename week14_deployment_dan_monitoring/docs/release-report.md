# Release Report — Week 14 (Kandidat Beta 1.1.0+2)

Tanggal laporan: 2026-12-08
Branch: `main` · Commit dasar: `6cb0ce199faa12a98f4b9d6543555e55af02ac7f`
Status pekerjaan: **belum di-commit, belum di-push** (menunggu review)

## 1. Identitas kandidat

| Item | Nilai |
|---|---|
| Nama aplikasi | Daftar Tugas (`week14_deployment_dan_monitoring`) |
| Versi aplikasi | `1.1.0` |
| Build number / versionCode | `2` |
| Versi lengkap | `1.1.0+2` |
| Application ID | `com.example.week14_deployment_dan_monitoring` |
| Branch | `main` |
| Commit dasar | `6cb0ce199faa12a98f4b9d6543555e55af02ac7f` |
| Commit kandidat | belum dibuat |
| Usulan tag | `v1.1.0-beta.1` setelah lolos review |
| Flutter / Dart | 3.47.2 / 3.13.2 |

Perubahan dari kandidat sebelumnya (Week 13 `1.0.0+1`): integrasi
`firebase_core` + `firebase_crashlytics` + `firebase_analytics`, handler error
global, layar Telemetry & beta, event `beta_feedback_sent`, sanitasi log,
perbaikan P0 navigasi tombol Telemetry, dan naiknya versi ke `1.1.0+2`.

## 2. Artefak

| Artefak | Path | Ukuran | SHA-256 |
|---|---|---:|---|
| AAB | `build/app/outputs/bundle/release/app-release.aab` | 49.979.883 byte (47,66 MB) | `C1E3BBE242BE1C4B17606951A20580397A9E336AD7229B242BA06DFC98C9A5EA` |
| APK | `build/app/outputs/flutter-apk/app-release.apk` | 49.455.211 byte (47,16 MB) | `62656577A524A1E1C201DF2E39683691B8DEC00ED49F45C062C74E7B49B941EC` |
| Mapping | `build/app/outputs/mapping/release/mapping.txt` | — | `FE4DDE76AADFFEF27BD57018F2CC04CD1D86A21B533C235AEDD8BC51EE18933F` |

Bukti: `screenshots/07-artifact-info.png`, `screenshots/06-build-appbundle.png`,
`screenshots/12-build-apk.png`.

## 3. Hasil pemeriksaan

Dijalankan pada working tree kandidat final:

| Pemeriksaan | Perintah | Hasil |
|---|---|---|
| Dependency | `flutter pub get` | Lulus |
| Format | `dart format --output=none --set-exit-if-changed .` | 21 file, 0 changed |
| Analyze | `flutter analyze --fatal-infos` | `No issues found!` |
| Test | `flutter test` | 40 test lulus |
| Build AAB | `flutter build appbundle --release` | Lulus, 47,66 MB |
| Build APK | `flutter build apk --release` | Lulus, 47,16 MB |

Test yang relevan dengan telemetry (21 test):

| File | Jumlah | Cakupan |
|---|---:|---|
| `test/log_sanitizer_test.dart` | 11 | email, token, secret, API key, UUID, hex, query URL |
| `test/telemetry_service_test.dart` | 5 | mode lokal, logger/recorder, fatal flag, sanitasi parameter |
| `test/beta_telemetry_page_test.dart` | 4 | versi/build, event, non-fatal, status fatal |
| `test/task_app_navigation_test.dart` | 1 | regression: tombol Telemetry membuka halaman |

## 4. Distribusi dan uji perangkat

| Item | Status |
|---|---|
| Perangkat fisik | **realme RMX3760, Android 15 (API 35), serial `0I7391*****1088` (disamarkan sebagian)** |
| Instalasi APK via `adb install -r` | **Success** |
| Aplikasi dibuka (`am start`) | **Berhasil**, tanpa crash |
| Tambah tugas "Uji perangkat" | **Berhasil** |
| Validasi judul kosong | **Berhasil** — "Judul tugas tidak boleh kosong" |
| Buka Telemetry & beta | **Berhasil** setelah perbaikan P0 |
| Event `beta_feedback_sent` | **Event tercatat = 1** (mode lokal) |
| Error non-fatal uji | **Error tercatat = 1** (mode lokal) |
| Play Console Internal testing | **Tidak dilakukan** — tidak ada akses |
| Firebase App Distribution | **Tidak dilakukan** — tidak ada akses |
| Tautan opt-in / daftar tester publik | **Tidak dibuat** |
| Dashboard Crashlytics/Analytics | **Belum terverifikasi** — tidak ada Firebase project |

Distribusi yang benar-benar dilakukan adalah **instalasi privat via ADB** ke satu
perangkat fisik. Bukan Play Console/App Distribution, sehingga tidak ada tautan
opt-in atau daftar tester. Bukti: `screenshots/17-device-test.png`,
`screenshots/20-device-home.png`, `21-device-telemetry.png`,
`22-device-telemetry-result.png`, `23-device-telemetry-scrolled.png`,
`24-device-add-task.png`.

## 5. Bukti uji telemetry

| Verifikasi | Status | Bukti |
|---|---|---|
| Event `beta_feedback_sent` + `screen_name=home` tercatat | Lulus di test & perangkat | `screenshots/11-telemetry-tests.png`, `22-device-telemetry-result.png` |
| Error non-fatal buatan tercatat sebagai non-fatal | Lulus di test & perangkat | `screenshots/11-telemetry-tests.png`, `23-device-telemetry-scrolled.png` |
| Parameter sensitif dinormalisasi (`bagas@example.com` → `bagas_example_com`) | Lulus di test | `screenshots/05-flutter-test.png` |
| Log disamarkan sebelum dipakai di laporan/AI | Lulus | `screenshots/09-log-sanitizer.png` |
| Event/error terlihat di dashboard Crashlytics/Analytics | **Belum** | `screenshots/14-dashboard-limitation.png` |
| Fatal crash test di perangkat uji | **Belum** — Firebase belum aktif | dinonaktifkan via flag |

Penyebab belum terverifikasi di dashboard: tidak ada project Firebase dan tidak
ada `google-services.json`/konfigurasi `flutterfire`. Di perangkat, aplikasi
menampilkan error asli `Failed to load FirebaseOptions from resource` lalu
jatuh ke mode lokal. Kode sudah menyiapkan handler dan fallback; verifikasi
dashboard tidak boleh dikarang.

## 6. Temuan

| # | Temuan | Bukti | Dampak |
|---|---|---|---|
| F1 | **P0: tombol Telemetry tidak membuka halaman** karena `Navigator.of(context)` memakai context di atas `MaterialApp` | `screenshots/17-device-test.png` | Fitur telemetry tidak bisa diakses; ditemukan saat uji perangkat |
| F2 | Firebase belum dikonfigurasi | `screenshots/14-dashboard-limitation.png`, `21-device-telemetry.png` | Event/error hanya mode lokal, belum masuk dashboard |
| F3 | Tidak ada akses Play Console/App Distribution | `screenshots/15-distribution-limitation.png` | Rilis internal belum bisa diunggah |
| F4 | Kotlin incremental cache gagal lintas drive C:/D: | log build | Build AAB pertama gagal |
| F5 | Release memakai debug signing | `android/app/build.gradle.kts` | Belum layak Play Store |
| F6 | Fatal crash belum diuji | `screenshots/10-telemetry-screen.png` | Jalur fatal belum terbukti |

**Perbaikan F1:** `home` dibungkus `Builder` sehingga `Navigator.of(context)`
berada di bawah `MaterialApp`. Ditambahkan regression test
`test/task_app_navigation_test.dart`; build ulang, instal ulang, dan tombol
terbukti berfungsi di perangkat.

**Perbaikan F4:** `kotlin.incremental=false` dan
`kotlin.compiler.execution.strategy=in-process` di `android/gradle.properties`.

## 7. Dampak

- **Pengguna perangkat uji:** aplikasi berjalan, alur utama lulus, telemetry
  dapat dibuka dan event/error tercatat lokal.
- **Kualitas rilis:** satu bug P0 berhasil dicegah masuk lebih jauh berkat uji
  perangkat. Namun telemetry end-to-end masih belum terbukti di dashboard.
- **Keamanan/privasi:** tidak ada secret/keystore di repository. Event dirancang
  non-sensitif; log disamarkan. Verifikasi tidak adanya PII di dashboard belum
  bisa dilakukan tanpa Firebase.
- **Rilis publik:** terblokir oleh debug signing, dashboard yang belum
  terverifikasi, dan uji multi-perangkat yang belum dilakukan.

## 8. Keputusan rilis

**TAHAN (hold) perluasan distribusi beta.**

Kandidat layak untuk **review internal dan uji terbatas di perangkat**. Perluasan
ditahan sampai:

1. Firebase dikonfigurasi dan event/error terverifikasi di dashboard dengan versi
   `1.1.0 (2)`;
2. uji di lebih dari satu perangkat/OS dan data crash-free terkumpul;
3. signing release memakai keystore produksi;
4. rilis diunggah ke Internal testing/App Distribution dan dicatat.

Tidak ada versi stabil sebelumnya yang perlu di-rollback karena track rilis
belum pernah dibuat. Jika distribusi sudah berjalan dan ditemukan masalah alur
utama, hentikan perluasan, catat bukti/dampak/penanggung jawab, rollback track,
lalu rilis perbaikan dengan build number baru.

## 9. Langkah berikutnya

1. Review dan setujui perubahan; commit + tag `v1.1.0-beta.1`.
2. Buat project Firebase dan jalankan `flutterfire configure`.
3. Build ulang dengan konfigurasi Firebase, unggah AAB ke Internal testing /
   APK ke App Distribution.
4. Uji perangkat lagi pada build Firebase: tambah tugas, validasi, buka Telemetry.
5. Picu `beta_feedback_sent` dan satu error non-fatal; tunggu dashboard.
6. Screenshot dashboard asli (versi, stack trace, event) tanpa data pribadi.
7. Uji multi-perangkat/OS, kumpulkan crash-free sessions/users.
8. Konfigurasi keystore produksi sebelum publikasi.
9. Perluas beta hanya bila gerbang di README 7.1 terpenuhi.

## 10. Penggunaan AI dan sanitasi log

AI dipakai untuk merancang `TelemetryService`, sanitizer, dan struktur laporan.
Konteks yang diberikan hanya log **dummy yang sudah disamarkan**. Saran AI
diverifikasi dengan `flutter analyze --fatal-infos`, `flutter test`, dan uji
perangkat. Contoh koreksi: flag regex inline `(?i)` ditolak analyzer
(`valid_regexps`) dan diganti `caseSensitive: false`. Bug navigasi P0 ditemukan
lewat uji perangkat, bukan dari klaim AI. Detail:
`docs/ai-log-sanitized.md` dan `screenshots/09-log-sanitizer.png`.

## 11. Referensi

- <https://docs.flutter.dev/deployment/android>
- <https://firebase.flutter.dev/docs/overview>
- <https://firebase.flutter.dev/docs/crashlytics/overview>
- <https://firebase.flutter.dev/docs/analytics/overview>
- <https://support.google.com/googleplay/android-developer/answer/9845334>
- <https://firebase.google.com/docs/app-distribution>