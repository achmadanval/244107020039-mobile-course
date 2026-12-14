# Jobsheet #13 - CI/CD Flutter dengan GitHub Actions

| | |
|---|---|
| Nama | Achmad Anval Adhiem Allain |
| NIM | 244107020039 |
| Kelas | TI-3E |
| Mata kuliah | Pemrograman Mobile |
| Flutter | 3.47.2 (stable) / Dart 3.13.2 |
| Nama package | `week12_pengujian_dan_jaminan_kualitas` |
| Versi saat ini | `1.1.0+2` (naik dari `1.0.0+1`) |

---

## 1. Tujuan & Ringkasan Pipeline

Mengotomasi pemeriksaan kualitas kode, pengujian unit/widget dengan cakupan, serta build rilis Android (`.apk` dan `.aab`) menggunakan GitHub Actions setiap kali terjadi `push` atau `pull_request` ke branch `main` (maupun pemicu manual `workflow_dispatch`).

File workflow berada di root repository Git:
- [`.github/workflows/flutter-ci.yml`](../.github/workflows/flutter-ci.yml)

---

## 2. Konfigurasi Workflow CI/CD

Isi ringkas `.github/workflows/flutter-ci.yml`:

- **Trigger**: `push` & `pull_request` pada branch `main`, plus `workflow_dispatch`.
- **Keamanan & Konkurensi**:
  - `permissions: contents: read` (prinsip least privilege).
  - `concurrency` per workflow + ref dengan `cancel-in-progress: true` agar run lama dibatalkan saat commit baru masuk.
- **Working directory**: `13-week-13-ci-cd` (karena repository ini memuat beberapa folder praktikum mingguan).
- **Tahapan Job `test-and-build` (`ubuntu-latest`)**:
  1. `actions/checkout@v4`
  2. `subosito/flutter-action@v2` (`channel: stable`)
  3. `flutter pub get`
  4. `dart format --output=none --set-exit-if-changed .`
  5. `flutter analyze --fatal-infos`
  6. `flutter test --coverage`
  7. `flutter build apk --release`
  8. `flutter build appbundle --release`
  9. `actions/upload-artifact@v4` menyimpan artefak `android-builds` (`app-release.apk` dan `app-release.aab`, `if-no-files-found: error`, `retention-days: 7`).

---

## 3. Verifikasi Lokal Sebelum Push

Seluruh perintah pemeriksaan yang dijalankan workflow telah diuji secara lokal di `13-week-13-ci-cd/`:

| Pemeriksaan | Perintah | Hasil | Bukti |
|---|---|---|---|
| Resolusi dependensi | `flutter pub get` | `Got dependencies!` | [`screenshots/01-pub-get.txt`](screenshots/01-pub-get.txt) |
| Format kode Dart | `dart format --output=none --set-exit-if-changed .` | `Formatted 12 files (0 changed)` | [`screenshots/02-dart-format.txt`](screenshots/02-dart-format.txt) |
| Analisis statis ketat | `flutter analyze --fatal-infos` | `No issues found! (ran in 16.7s)` | [`screenshots/03-flutter-analyze.txt`](screenshots/03-flutter-analyze.txt) |
| Test & coverage | `flutter test --coverage` | `19` test lulus (`All tests passed!`) | [`screenshots/04-flutter-test-coverage.txt`](screenshots/04-flutter-test-coverage.txt) |
| Build APK rilis | `flutter build apk --release` | `app-release.apk` (`45.7MB`) | [`screenshots/05-build-apk-aab.txt`](screenshots/05-build-apk-aab.txt) |
| Build AAB rilis | `flutter build appbundle --release` | `app-release.aab` (`45.2MB`) | [`screenshots/05-build-apk-aab.txt`](screenshots/05-build-apk-aab.txt) |

---

## 4. Dokumentasi Versioning (`pubspec.yaml`)

- **Versi sebelumnya**: `1.0.0+1`
- **Versi pada commit ini**: `1.1.0+2` (semantic version `1.1.0` untuk penambahan pipeline CI/CD yang kompatibel, build number dinaikkan menjadi `2`).
- **Rencana versi berikutnya**:
  - Perbaikan bug kecil (patch): `1.1.1+3`
  - Penambahan fitur baru yang kompatibel (minor): `1.2.0+4`
  - Perubahan besar tidak kompatibel (major): `2.0.0+5`
- **Git tag**: Tag rilis (misalnya `v1.1.0`) dipasang pada commit di `main` yang sudah lolos seluruh pemeriksaan CI untuk menautkan source code, log pipeline, dan artefak build.

---

## 5. Risiko Keamanan & Pengelolaan Secrets

| Aspek | Kondisi Saat Ini | Risiko & Penanganan yang Diperlukan |
|---|---|---|
| Signing rilis Android | `android/app/build.gradle.kts` masih memakai `signingConfigs.getByName("debug")` untuk build release | **Risiko**: APK/AAB ditandatangani debug key sehingga tidak dapat diunggah ke Google Play Console. **Mitigasi**: simpan file keystore base64, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, dan `KEY_PASSWORD` di **GitHub Actions Secrets**; dekode keystore hanya pada workflow rilis yang dibatasi (bukan pada workflow `pull_request`). |
| Secret di repository & log | Tidak ada API key/token privat di kode sumber | Jangan commit `.env`, `key.properties`, atau `*.jks`/`*.keystore`; jangan mencetak secret ke stdout/log CI. |
| Konfigurasi `--dart-define` | Belum menggunakan variabel `--dart-define` sensitif | Nilai yang diteruskan melalui `--dart-define` dikompilasi ke binary klien dan dapat diekstrak; hanya gunakan untuk URL publik atau nama environment, bukan credential privat. |
| Izin workflow | `permissions: contents: read` | Membatasi `GITHUB_TOKEN` agar hanya dapat membaca isi repo; memperkecil dampak jika ada langkah pihak ketiga bermasalah. |

---

## 6. Jawaban Refleksi

### 6.1 Masalah apa yang ditemukan otomatis sebelum perubahan di-merge?
Pipeline CI secara otomatis menangkap ketidaksesuaian format Dart (`dart format --output=none --set-exit-if-changed .`), peringatan/info linter maupun kesalahan tipe (`flutter analyze --fatal-infos`), regresi logika/UI (`flutter test --coverage`), serta kegagalan kompilasi Android rilis (`flutter build apk --release` dan `flutter build appbundle --release`) sebelum kode digabung ke branch utama.

### 6.2 Informasi apa yang Anda butuhkan untuk menyelidiki build yang gagal?
1. Nama job dan step yang gagal pada tab **Actions** (misalnya gagal di format, analyze, test, atau Gradle build).
2. Log lengkap step beserta pesan error, stack trace, atau nama file/baris yang gagal.
3. Hash commit, branch pemicu, serta perbedaan (`git diff`) terhadap commit sebelumnya yang masih hijau.
4. Versi Flutter/Dart dan Gradle/Java yang digunakan runner (`ubuntu-latest`) serta status artefak `android-builds` bila kegagalan terjadi di tahap upload.

### 6.3 Bagian mana yang masih perlu persetujuan atau pemeriksaan manual sebelum rilis?
1. Validasi signing produksi (menggunakan keystore rilis resmi, bukan debug signing) dan pemeriksaan izin aplikasi pada `AndroidManifest.xml`.
2. Uji langsung di perangkat fisik / emulator untuk memastikan UI, navigasi, dan perilaku nyata tidak bermasalah (termasuk `integration_test`).
3. Tinjauan kode (code review) dan persetujuan reviewer pada Pull Request serta konfirmasi catatan rilis + tag versi sebelum distribusi ke Play Store.
