# Jobsheet #14 — Deployment dan Monitoring

| | |
|---|---|
| Nama | Bagas Ardiansa Putra |
| NIM | 244107020166 |
| Kelas | TI-3D |
| Mata kuliah | Pemrograman Mobile |
| Flutter | 3.47.2 (stable) / Dart 3.13.2 |
| Nama package | `week14_deployment_dan_monitoring` |
| Versi kandidat | **1.1.0+2** (versionName `1.1.0`, versionCode `2`) |
| Branch kerja | `main` |
| Commit dasar (HEAD) | `6cb0ce199faa12a98f4b9d6543555e55af02ac7f` |
| Status git | Perubahan **belum di-commit** dan **belum di-push** (untracked), sesuai instruksi untuk direview lebih dulu |
| Folder project | `week14_deployment_dan_monitoring` |

> **Pernyataan jujur.** Lingkungan pengerjaan **tidak memiliki** akses Firebase
> project, Google Play Console, maupun Firebase App Distribution. Namun ada
> **satu perangkat Android fisik** yang terhubung melalui ADB
> (`0I7391*****1088`, realme RMX3760, Android 15). Karena itu:
> - AAB dan APK **benar-benar dibangun** dan hash-nya dicatat.
> - Aplikasi **benar-benar diinstal dan diuji** di perangkat fisik lewat ADB,
>   termasuk tambah tugas, validasi judul kosong, dan layar Telemetry.
> - Integrasi Crashlytics/Analytics **benar-benar ditulis di kode**; karena
>   Firebase belum dikonfigurasi, aplikasi berjalan di mode lokal (fallback).
> - **Screenshot dashboard Crashlytics/Analytics tidak dibuat** karena belum
>   pernah ada data yang benar-benar diterima dashboard. Bukti palsu tidak
>   dibuat.
> - Unggah ke Play Console Internal testing / Firebase App Distribution
>   **tidak dilakukan** karena tidak ada akses. Distribusi privat yang dilakukan
>   adalah instalasi APK langsung via ADB ke perangkat fisik.

---

## Ringkasan hasil

| Item | Hasil |
|---|---|
| Versi / build number | `1.1.0+2` (naik dari `1.0.0+1` di Week 13) |
| `flutter pub get` | Lulus |
| `dart format --output=none --set-exit-if-changed .` | Lulus, 21 file, **0 changed** |
| `flutter analyze --fatal-infos` | Lulus, **No issues found!** |
| `flutter test` | Lulus, **40 test** (21 di antaranya telemetry/sanitasi/navigasi) |
| `flutter build appbundle --release` | Lulus, AAB **47,66 MB** |
| `flutter build apk --release` | Lulus, APK **47,16 MB** |
| Distribusi Play Console / App Distribution | **Tidak dilakukan** (tidak ada akses) |
| Distribusi privat via ADB | **Dilakukan** ke realme RMX3760 (Android 15) |
| Verifikasi dashboard Crashlytics/Analytics | **Tidak dilakukan** (tidak ada Firebase project) |
| Uji perangkat Android | **Dilakukan** di realme RMX3760 (Android 15, API 35) |
| Keputusan rilis | **TAHAN perluasan beta**, artefak siap untuk review internal |
| Commit / push | **Belum** (menunggu review pemilik repository) |

---

## 1. Menyiapkan kandidat rilis

### 1.1 Versi dan commit

`pubspec.yaml`:

```yaml
version: 1.1.0+2
```

- `1.1.0` = versi aplikasi. Dipilih **minor** karena ada kemampuan baru yang
  terlihat di aplikasi: layar Telemetry & beta dan integrasi monitoring.
- `+2` = build number / `versionCode` Android. Menaikkan dari `+1` (Week 13)
  memastikan setiap unggahan baru punya `versionCode` lebih besar.
- `versionName 1.1.0` dan `versionCode 2` terverifikasi dari
  `build/app/outputs/apk/release/output-metadata.json`
  ([`screenshots/07-artifact-info.png`](screenshots/07-artifact-info.png)).

**Kaitan dengan commit.** Karena instruksi melarang commit/push sebelum review,
kandidat ini diikat ke:

| Item | Nilai |
|---|---|
| Commit dasar | `6cb0ce199faa12a98f4b9d6543555e55af02ac7f` |
| Subjek commit dasar | `feat: add root build.gradle.kts for android project configuration` |
| Status kandidat | Working tree lokal, folder Week 14 masih `untracked` |
| Commit kandidat | **Belum dibuat** (menunggu persetujuan) |
| Usulan pesan commit | `feat(week14): add beta telemetry, release candidate, and release report` |
| Usulan tag setelah lolos review | `v1.1.0-beta.1` (tag tidak memakai `+2`) |

Bukti branch, HEAD, dan status: [`screenshots/13-git-state.png`](screenshots/13-git-state.png).

### 1.2 Perubahan dan batasan (catatan rilis)

Catatan rilis lengkap: [`docs/release-notes-1.1.0+2.md`](docs/release-notes-1.1.0+2.md).

**Perubahan utama**

1. Menambahkan dependency `firebase_core`, `firebase_crashlytics`, dan
   `firebase_analytics`.
2. Menambahkan handler error global `FlutterError.onError` dan
   `PlatformDispatcher.instance.onError` yang mengarah ke Crashlytics **hanya
   jika Firebase berhasil diinisialisasi**.
3. Menambahkan layar **Telemetry & beta** untuk memicu satu event Analytics
   non-sensitif dan satu error non-fatal buatan.
4. Menambahkan mode lokal (*graceful degradation*) agar aplikasi tetap berjalan
   saat Firebase belum dikonfigurasi, tanpa berpura-pura mengirim data.
5. Menambahkan `sanitizeLog()` dan 11 test untuk menyamarkan email, token,
   API key, UUID, hash panjang, dan query URL sebelum log dipakai di laporan/AI.
6. Menaikkan versi menjadi `1.1.0+2`.

**Batasan yang diketahui**

- Firebase belum dikonfigurasi (`flutterfire configure` belum dijalankan karena
  tidak ada akses project Firebase).
- Signing release masih memakai **debug signing** (lihat 1.4).
- Unggah ke Play Console Internal testing / App Distribution belum dilakukan.
- Uji perangkat sudah dilakukan di **satu** perangkat fisik; pengujian multi-
  perangkat/OS belum.
- Event/error baru terverifikasi lewat test, mode lokal, dan layar perangkat,
  **belum** lewat dashboard.

### 1.3 Pemeriksaan dan build

Semua perintah dijalankan dari folder `week14_deployment_dan_monitoring` pada
branch `main`.

| Perintah | Hasil | Bukti |
|---|---|---|
| `flutter pub get` | `Got dependencies!`, exit 0 | [`02-pub-get.png`](screenshots/02-pub-get.png) |
| `dart format --output=none --set-exit-if-changed .` | `Formatted 21 files (0 changed)`, exit 0 | [`03-format-check.png`](screenshots/03-format-check.png) |
| `flutter analyze --fatal-infos` | `No issues found!`, exit 0 | [`04-analyze.png`](screenshots/04-analyze.png) |
| `flutter test` | `All tests passed!` — **40 test** | [`05-flutter-test.png`](screenshots/05-flutter-test.png) |
| `flutter build appbundle --release` | `Built ... app-release.aab (47.7MB)`, exit 0 | [`06-build-appbundle.png`](screenshots/06-build-appbundle.png) |
| `flutter build apk --release` | `Built ... app-release.apk (47.2MB)`, exit 0 | [`12-build-apk.png`](screenshots/12-build-apk.png) |

Project ini juga sudah ditambahkan ke matriks `.github/workflows/ci.yml`, tetapi
workflow **belum dijalankan** karena pekerjaan belum di-push. Hasil CI di GitHub
harus diisi setelah pemilik repository melakukan push; jangan mengarang status
CI.

![Pemeriksaan analyzer bersih](screenshots/04-analyze.png)

![Semua 40 test lulus](screenshots/05-flutter-test.png)

**Kendala build nyata dan perbaikannya.** Build AAB pertama gagal karena Kotlin
incremental cache tidak bisa menutup cache ketika source plugin Firebase berada
di `C:\Users\...\Pub\Cache` sedangkan project berada di drive `D:`
(`this and base files have different roots`). Perbaikan: menambahkan ke
`android/gradle.properties`:

```properties
kotlin.incremental=false
kotlin.compiler.execution.strategy=in-process
```

Setelah `flutter clean`, `flutter pub get`, dan build ulang, AAB berhasil. Tidak
ada pemeriksaan yang dihapus atau dilonggarkan.

### 1.4 Konfigurasi release dan signing

| Item | Kondisi |
|---|---|
| Build type | `release` |
| Signing | **Debug signing** (`signingConfig = signingConfigs.getByName("debug")`) |
| Keystore produksi | Belum ada (sengaja tidak dibuat/di-commit) |
| `minSdkVersionForDexing` | 24 (dari output metadata build) |
| Application ID | `com.example.week14_deployment_dan_monitoring` |
| Mapping / deobfuscation | `build/app/outputs/mapping/release/mapping.txt` tersedia |

Debug signing hanya layak untuk uji internal, **bukan** untuk Play Store. Sebelum
publikasi, buat keystore produksi, simpan di luar repository, dan suplai lewat
secret/CI yang aman. Tidak ada keystore, password, atau token yang ditambahkan ke
repository maupun log.

### 1.5 Artefak rilis

| Artefak | Path | Ukuran | SHA-256 |
|---|---|---:|---|
| AAB | `build/app/outputs/bundle/release/app-release.aab` | 49.979.883 byte (47,66 MB) | `C1E3BBE242BE1C4B17606951A20580397A9E336AD7229B242BA06DFC98C9A5EA` |
| APK | `build/app/outputs/flutter-apk/app-release.apk` | 49.455.211 byte (47,16 MB) | `62656577A524A1E1C201DF2E39683691B8DEC00ED49F45C062C74E7B49B941EC` |
| Mapping | `build/app/outputs/mapping/release/mapping.txt` | — | `FE4DDE76AADFFEF27BD57018F2CC04CD1D86A21B533C235AEDD8BC51EE18933F` |

![Versi, path, ukuran, dan SHA-256](screenshots/07-artifact-info.png)

AAB disimpan lokal bersama catatan commit dan hasil pemeriksaan ini. **Jangan
membagikan AAB secara publik**; bagikan hanya melalui track internal kepada
tester yang disetujui.

---

## 2. Mendistribusikan melalui pengujian internal

### 2.1 Status akses

| Layanan | Status |
|---|---|
| Google Play Console (Internal testing) | **Tidak tersedia** |
| Firebase App Distribution | **Tidak tersedia** |
| Perangkat Android fisik | **Tersedia** — realme RMX3760, Android 15 (API 35), serial `0I7391*****1088` (disamarkan sebagian) |
| Emulator Android | Tidak dipakai (dihentikan atas instruksi) |

**Distribusi privat yang benar-benar dilakukan:** APK release diinstal langsung
ke perangkat fisik melalui ADB (`adb install -r`). Ini bukan Play Console atau
Firebase App Distribution, dan tidak ada tautan opt-in/daftar tester publik.
Bukti: [`screenshots/15-distribution-limitation.png`](screenshots/15-distribution-limitation.png),
[`17-device-test.png`](screenshots/17-device-test.png), dan screenshot perangkat
`20`–`24`.

### 2.2 Hasil uji di perangkat fisik

| Item | Hasil |
|---|---|
| Instalasi `adb install -r` | **Success** |
| Aplikasi dibuka (`am start`) | Berhasil, tanpa crash |
| Tambah tugas "Uji perangkat" | Berhasil masuk daftar |
| Validasi judul kosong | Muncul "Judul tugas tidak boleh kosong" |
| Buka Telemetry & beta | Berhasil (setelah perbaikan bug navigasi) |
| Kirim `beta_feedback_sent` | Event tercatat = 1 (mode lokal) |
| Kirim error non-fatal | Error tercatat = 1 (mode lokal) |
| Firebase | Gagal init (`Failed to load FirebaseOptions...`), fallback lokal |

**Temuan P0 nyata saat uji perangkat:** tombol Telemetry memakai
`Navigator.of(context)` dari context di atas `MaterialApp`, sehingga tap tidak
membuka halaman apa pun. Diperbaiki dengan membungkus `home` memakai `Builder`
(lib/main.dart), lalu ditambahkan regression test
`test/task_app_navigation_test.dart`. Setelah build ulang dan instal ulang,
tombol berfungsi di perangkat. Ini membuktikan pentingnya uji perangkat, bukan
hanya test/widget.

### 2.3 Ceklis distribusi via Play Console / App Distribution (belum dijalankan)

1. unggah AAB ke track **Internal testing** atau APK ke **App Distribution**;
2. catat versi `1.1.0+2`, commit, dan tanggal unggah;
3. tambahkan tester lewat daftar email/grup yang diizinkan;
4. bagikan tautan opt-in **hanya** kepada tester;
5. minta tester menjalankan alur utama di perangkatnya.

### 2.4 Format bukti yang diminta dari tester

Untuk setiap laporan, kumpulkan:

| Field | Contoh |
|---|---|
| Versi / build | `1.1.0+2` |
| Perangkat & OS | `Pixel 6, Android 14` (contoh format) |
| Langkah reproduksi | 1) buka aplikasi 2) isi judul kosong 3) tekan Simpan |
| Hasil yang diharapkan | Muncul pesan "Judul tugas tidak boleh kosong" |
| Hasil aktual | (diisi tester) |
| Bukti | screenshot/video yang **sudah disamarkan** |

Tester **tidak boleh** diminta mengirim kredensial, token, email, atau data
pribadi. Jangan mengirim isi formulir ke layanan monitoring.

---

## 3. Mengumpulkan crash dan event Analytics

### 3.1 Persiapan Firebase

Dependency ditambahkan dengan:

```bash
flutter pub add firebase_core firebase_crashlytics firebase_analytics
```

`flutterfire configure` **belum dijalankan** karena tidak ada akun/project
Firebase pada lingkungan ini. Agar aplikasi tidak crash saat start, inisialisasi
dibuat aman: jika Firebase gagal, aplikasi masuk mode lokal.

Kode inisialisasi dan handler error (`lib/telemetry/telemetry_service.dart`):

```dart
await Firebase.initializeApp();
final crashlytics = FirebaseCrashlytics.instance;
final analytics = FirebaseAnalytics.instance;

FlutterError.onError = crashlytics.recordFlutterFatalError;
PlatformDispatcher.instance.onError = (error, stack) {
  crashlytics.recordError(error, stack, fatal: true);
  return true;
};

await analytics.setAnalyticsCollectionEnabled(true);
```

`main()` menunggu inisialisasi telemetry sebelum menjalankan aplikasi:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final telemetry = await TelemetryBootstrap.initialize();
  runApp(TaskApp(
    service: TaskService(InMemoryTaskRepository()),
    telemetry: telemetry,
  ));
}
```

### 3.2 Event non-sensitif

Event yang dipakai:

```text
Nama event : beta_feedback_sent
Parameter  : screen_name = home
```

Arti: tester/pengembang menekan tombol evaluasi beta dari layar `home`. Yang
dikirim hanya **nama layar yang sudah dinormalisasi** (huruf kecil, hanya
`a-z0-9_`), bukan isi formulir, email, token, atau ID pengguna. Katalog lengkap:
[`docs/event-catalog.md`](docs/event-catalog.md).

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {'screen_name': sanitizeEventName(screenName)},
);
```

### 3.3 Mode lokal (demonstrasi alternatif)

Karena Firebase belum dikonfigurasi, aplikasi berjalan di **mode lokal**:

- event dan error dicatat di memori + console, **tidak dikirim ke server**;
- UI menampilkan status "Mode lokal (tidak dikirim)" dan jumlah event/error;
- fatal test dinonaktifkan kecuali build Firebase + `--dart-define=ALLOW_FATAL_TEST=true`
  pada perangkat uji.

Screenshot UI asli (dirender dari widget Flutter, bukan mockup):

![Layar Telemetry & beta dalam mode lokal](screenshots/10-telemetry-screen.png)

### 3.4 Uji fatal crash

Uji fatal crash **tidak dijalankan**. Alasannya: Firebase belum aktif (jadi
laporan tidak akan sampai dashboard) dan fatal test tidak boleh dijalankan pada
perangkat utama tanpa persiapan. Jika nanti dijalankan, wajib:

1. gunakan build/perangkat uji saja;
2. jalankan dengan `--dart-define=ALLOW_FATAL_TEST=true`;
3. verifikasi stack trace dan versi `1.1.0 (2)` di dashboard;
4. pastikan tidak ada data pribadi di laporan.

---

## 4. Menguji telemetry dan mengambil keputusan rilis

### 4.1 Verifikasi yang benar-benar dilakukan

| Verifikasi | Status | Bukti |
|---|---|---|
| Event `beta_feedback_sent` tercatat dengan parameter `screen_name` | Lulus di test | [`11-telemetry-tests.png`](screenshots/11-telemetry-tests.png) |
| Error non-fatal buatan tercatat sebagai non-fatal | Lulus di test | [`11-telemetry-tests.png`](screenshots/11-telemetry-tests.png) |
| Nama layar sensitif dinormalisasi (`bagas@example.com` → `bagas_example_com`) | Lulus di test | [`05-flutter-test.png`](screenshots/05-flutter-test.png) |
| Sanitasi log (email, token, API key, UUID, hash, query URL) | Lulus 11 test + demo | [`09-log-sanitizer.png`](screenshots/09-log-sanitizer.png) |
| Event/error muncul di dashboard Crashlytics/Analytics | **Belum** — tidak ada Firebase project | [`14-dashboard-limitation.png`](screenshots/14-dashboard-limitation.png) |
| Uji pada perangkat Android fisik | **Lulus** — realme RMX3760, Android 15 | [`17-device-test.png`](screenshots/17-device-test.png), [`20-device-home.png`](screenshots/20-device-home.png), [`21-device-telemetry.png`](screenshots/21-device-telemetry.png), [`22-device-telemetry-result.png`](screenshots/22-device-telemetry-result.png), [`23-device-telemetry-scrolled.png`](screenshots/23-device-telemetry-scrolled.png), [`24-device-add-task.png`](screenshots/24-device-add-task.png) |
| Tambah tugas & validasi judul kosong di perangkat | **Lulus** | [`24-device-add-task.png`](screenshots/24-device-add-task.png) |
| Navigasi tombol Telemetry di perangkat | **Lulus setelah perbaikan P0** | `test/task_app_navigation_test.dart`, [`17-device-test.png`](screenshots/17-device-test.png) |

Test telemetry/sanitasi/navigasi terdiri dari 21 test:

- `test/log_sanitizer_test.dart` — 11 test;
- `test/telemetry_service_test.dart` — 5 test;
- `test/beta_telemetry_page_test.dart` — 4 test;
- `test/task_app_navigation_test.dart` — 1 test (regression P0 navigasi).

### 4.2 Pantau dan triage

Saat dashboard tersedia, bandingkan:

- crash-free users/sessions;
- issue baru dan jumlah pengguna terdampak;
- versi aplikasi (harus `1.1.0 (2)`);
- laporan tester dan stack trace.

Data agregat adalah **sinyal**, bukan bukti tunggal akar masalah. Reproduksi bug
dan cocokkan dengan stack trace sebelum menyimpulkan.

### 4.3 Keputusan rilis

**Keputusan: TAHAN perluasan distribusi beta.**

Alasan (berbasis bukti yang ada):

1. Event/error belum terverifikasi di dashboard karena Firebase belum aktif;
   di perangkat terbukti aplikasi jatuh ke mode lokal.
2. Uji perangkat baru dilakukan di **satu** perangkat (realme RMX3760). Belum ada
   bukti multi-perangkat/OS dan belum ada data crash-free.
3. Build release masih memakai debug signing.
4. Unggah ke Play Console Internal testing / App Distribution belum dilakukan.
5. Uji perangkat menemukan bug P0 navigasi; build sudah diperbaiki dan diuji
   ulang, tetapi ini menunjukkan masih perlu verifikasi lebih luas.

Artefak **layak untuk review internal dan uji terbatas di perangkat**, tetapi
belum layak diperluas ke beta luas atau publik sampai lima hal di atas selesai.

**Prosedur menahan/rollback** (jika nanti distribusi sudah berjalan):

1. hentikan perluasan track / jangan tambah tester;
2. catat versi terdampak, bukti (stack trace, device, OS), dampak, penanggung
   jawab, dan target versi perbaikan;
3. rollback track ke build stabil sebelumnya bila tersedia;
4. perbaiki di kode, tambahkan regression test, lalu rilis dengan build number
   baru (`+3`, `+4`, dst.).

---

## 5. AI dan log

### 5.1 Penggunaan AI

AI dipakai sebagai alat bantu untuk:

- merancang abstraksi `TelemetryService` yang bisa diuji tanpa Firebase;
- merancang `sanitizeLog()` dan daftar pola rahasia;
- menyusun struktur laporan dan ceklis rilis.

Tidak ada token, email, ID pengguna, URL privat, atau payload sensitif yang
dikirim ke AI. Konteks log yang dipakai hanya **data dummy** yang sudah
disamarkan. Detail prompt, saran AI, dan verifikasinya:
[`docs/ai-log-sanitized.md`](docs/ai-log-sanitized.md).

### 5.2 Cara memverifikasi saran AI

Saran AI tidak diterima begitu saja. Contoh nyata:

- AI menyarankan regex dengan flag inline `(?i)`. `flutter analyze --fatal-infos`
  menandainya `valid_regexps`. Perbaikan: `RegExp(..., caseSensitive: false)`.
- Saran fallback Firebase diverifikasi dengan 5 test `TelemetryService` dan
  screenshot UI mode lokal.
- Saran parameter non-sensitif diverifikasi dengan test yang mengirim
  `bagas@example.com` dan memastikan yang tercatat hanya `bagas_example_com`.
- Uji perangkat menemukan bug P0 yang tidak tertangkap test awal (navigasi
  memakai context di atas `MaterialApp`). Perbaikan diverifikasi ulang di
  perangkat fisik + regression test; AI tidak dipakai untuk mengklaim bug ini
  sebagai benar tanpa bukti.

Setiap saran diverifikasi lewat minimal satu dari: `dart format`, `flutter
analyze --fatal-infos`, `flutter test`, atau reproduksi di kode. Jika tidak bisa
diverifikasi (mis. dashboard), saran **tidak** diklaim sebagai bukti.

---

## 6. Tugas — ceklis

- [x] Kandidat beta dengan versi/build `1.1.0+2`, commit dasar, AAB, dan hasil
      pemeriksaan tercatat.
- [ ] Unggah ke Internal testing / Firebase App Distribution — **tidak dapat
      dilakukan** (tidak ada akses), batasan didokumentasikan.
- [x] Distribusi privat via ADB dan **uji di perangkat fisik** (realme RMX3760,
      Android 15): instalasi, tambah tugas, validasi, Telemetry.
- [x] Crashlytics dan satu event Analytics non-sensitif dikonfigurasi di kode.
- [ ] Verifikasi pada dashboard — **tidak dapat dilakukan**, tidak dibuat bukti
      palsu; demonstrasi alternatif + uji mode lokal di perangkat disediakan.
- [x] `docs/release-report.md` berisi bukti, hasil uji, temuan, dampak,
      keputusan, dan langkah berikutnya.
- [x] Penggunaan AI, konteks log yang disamarkan, dan cara verifikasi dicatat.
- [x] Akses layanan yang tidak tersedia didokumentasikan sebagai batasan.
- [x] Tidak ada keystore, password, atau token di repository/log.
- [x] Tidak ada commit/push; pekerjaan diserahkan untuk review lebih dulu.

---

## 7. Jawaban refleksi

### 7.1 Bukti apa yang diperlukan sebelum memperluas distribusi beta?

Sebelum memperluas beta, minimal harus ada:

1. **Instalasi berhasil** dari artefak yang sama (AAB/APK dengan hash tercatat) di
   beberapa perangkat/OS perwakilan.
2. **Alur utama lulus** di perangkat: tambah tugas, validasi judul kosong,
   tampilan daftar, dan layar Telemetry.
3. **Tidak ada crash P0/P1** pada alur utama; crash-free sessions/users berada di
   ambang yang disepakati.
4. **Crashlytics menerima laporan** dengan versi `1.1.0 (2)`, stack trace terbaca,
   dan **tanpa** kredensial/data pribadi.
5. **Analytics menerima `beta_feedback_sent`** dengan `screen_name` yang benar.
6. **Signing release** memakai keystore produksi (bukan debug).
7. **Catatan rilis, daftar tester, dan kanal umpan balik** siap.
8. **Rencana rollback/penahanan** dan penanggung jawab jelas.

### 7.2 Bagaimana Anda memutuskan untuk menahan atau melanjutkan rilis?

Saya memakai gerbang keputusan:

- **Lanjutkan** jika semua pemeriksaan wajib lulus, tidak ada bug yang menyentuh
  alur utama, telemetry terverifikasi, dan perangkat uji sudah membuktikan
  instalasi + alur utama.
- **Tahan** jika ada bug yang berdampak pada alur utama/keamanan/pengguna,
  telemetry tidak terverifikasi, atau artefak belum diuji di perangkat.

Pada jobsheet ini keputusannya **TAHAN perluasan beta**: satu perangkat sudah
lulus uji alur utama (setelah bug P0 navigasi ditemukan dan diperbaiki), tetapi
verifikasi dashboard belum ada, uji multi-perangkat belum ada, dan signing masih
debug. Data agregat hanya dipakai sebagai sinyal awal; keputusan akhir harus
disertai reproduksi dan bukti. Alasan, bukti, penanggung jawab, dan target
perbaikan wajib dicatat sebelum rilis dilanjutkan.

### 7.3 Data apa yang tidak perlu dikirim ke layanan monitoring?

Yang **tidak boleh** dikirim ke Analytics, Crashlytics, maupun AI:

- isi formulir/teks bebas dan judul tugas pengguna;
- email, nama, nomor telepon, alamat, atau data pribadi lain;
- password, token, API key, cookie, header `Authorization`;
- ID pengguna mentah, UUID, nomor perangkat, atau advertising ID;
- URL privat beserta query string;
- lokasi presisi, kontak, atau isi file/gambar;
- payload request/response yang memuat data pengguna;
- screenshot/video yang belum disamarkan.

Yang boleh: nama event yang disepakati, nama layar yang dinormalisasi, versi
aplikasi, jenis perangkat/OS secara umum, dan stack trace yang sudah bebas
secret.

---

## 8. Kendala dan temuan

| # | Temuan | Dampak | Tindakan |
|---|---|---|---|
| 1 | Firebase project tidak tersedia | Dashboard tidak bisa diverifikasi; aplikasi fallback ke mode lokal | Mode lokal + dokumentasi batasan; tidak membuat bukti palsu |
| 2 | **P0: tombol Telemetry tidak membuka halaman** | Ditemukan saat uji perangkat fisik; fitur telemetry tidak bisa diakses | `home` dibungkus `Builder` agar context di bawah Navigator; regression test + verifikasi ulang di perangkat |
| 3 | Tidak ada akses Play Console / App Distribution | Unggah rilis internal tidak dilakukan | Ceklis distribusi disiapkan; distribusi privat via ADB dilakukan |
| 4 | Kotlin incremental cache gagal lintas drive | Build AAB pertama gagal | `kotlin.incremental=false` + `in-process`, lalu build ulang berhasil |
| 5 | Release masih debug signing | Tidak layak untuk Play Store | Dicatat sebagai blocker; keystore produksi belum dibuat |
| 6 | Warning native access Java/Gradle | Kosmetik, build exit 0 | Dibiarkan; tidak memengaruhi artefak |
| 7 | Fatal crash test belum dijalankan | Jalur fatal belum terbukti di dashboard | Dinonaktifkan via flag; hanya untuk perangkat uji |

---

## 9. Struktur folder

```text
week14_deployment_dan_monitoring/
├── android/
│   └── gradle.properties                 # heap + kotlin.incremental=false
├── docs/
│   ├── ai-log-sanitized.md               # prompt AI, log disamarkan, verifikasi
│   ├── event-catalog.md                  # arti event & parameter
│   ├── release-notes-1.1.0+2.md          # perubahan & batasan
│   └── release-report.md                 # laporan rilis utama
├── lib/
│   ├── app_info.dart
│   ├── main.dart
│   ├── telemetry/
│   │   ├── beta_telemetry_page.dart
│   │   ├── log_sanitizer.dart
│   │   └── telemetry_service.dart
│   └── ... (task app dari Week 13)
├── screenshots/                          # PNG bukti + raw-*.txt asli + screenshot perangkat
├── test/                                 # 40 test (termasuk regression navigasi)
├── tool/
│   ├── render_screenshots.ps1            # render raw txt -> PNG
│   ├── sanitize_demo.dart                # demo penyamaran log
│   └── screenshot_test.dart              # screenshot UI asli (golden)
├── pubspec.yaml                          # version: 1.1.0+2
└── README.md                             # laporan ini
```

---

## 10. Indeks screenshot

| File | Isi |
|---|---|
| [`01-environment.png`](screenshots/01-environment.png) | Flutter/Dart, branch `main`, HEAD, devices/emulators |
| [`02-pub-get.png`](screenshots/02-pub-get.png) | `flutter pub get` |
| [`03-format-check.png`](screenshots/03-format-check.png) | format 0 changed |
| [`04-analyze.png`](screenshots/04-analyze.png) | analyzer bersih |
| [`05-flutter-test.png`](screenshots/05-flutter-test.png) | 40 test lulus |
| [`06-build-appbundle.png`](screenshots/06-build-appbundle.png) | AAB berhasil |
| [`07-artifact-info.png`](screenshots/07-artifact-info.png) | versi, path, ukuran, SHA-256 |
| [`08-secret-audit.png`](screenshots/08-secret-audit.png) | audit secret |
| [`09-log-sanitizer.png`](screenshots/09-log-sanitizer.png) | demo penyamaran log |
| [`10-telemetry-screen.png`](screenshots/10-telemetry-screen.png) | UI Telemetry & beta (mode lokal) |
| [`11-telemetry-tests.png`](screenshots/11-telemetry-tests.png) | test telemetry/sanitasi |
| [`12-build-apk.png`](screenshots/12-build-apk.png) | APK berhasil |
| [`13-git-state.png`](screenshots/13-git-state.png) | status git, belum commit/push |
| [`14-dashboard-limitation.png`](screenshots/14-dashboard-limitation.png) | batasan verifikasi dashboard |
| [`15-distribution-limitation.png`](screenshots/15-distribution-limitation.png) | status distribusi & uji perangkat (jujur) |
| [`16-final-checks.png`](screenshots/16-final-checks.png) | pemeriksaan akhir: format, analyze, test, git status |
| [`17-device-test.png`](screenshots/17-device-test.png) | info device, langkah uji, temuan P0 yang diperbaiki |
| [`20-device-home.png`](screenshots/20-device-home.png) | screenshot perangkat fisik: layar utama |
| [`21-device-telemetry.png`](screenshots/21-device-telemetry.png) | screenshot perangkat: layar Telemetry & beta |
| [`22-device-telemetry-result.png`](screenshots/22-device-telemetry-result.png) | event & error tercatat (1/1) |
| [`23-device-telemetry-scrolled.png`](screenshots/23-device-telemetry-scrolled.png) | detail mode lokal & privasi |
| [`24-device-add-task.png`](screenshots/24-device-add-task.png) | tambah tugas di perangkat |

> Semua PNG bukti terminal dirender dari output asli (`screenshots/raw-*.txt`).
> Screenshot perangkat (20–24) diambil dengan `adb exec-out screencap -p` dari
> perangkat fisik realme RMX3760. **Screenshot dashboard tidak dibuat** karena
> dashboard memang belum pernah menerima data (tidak boleh dipalsukan).

---

## 11. Langkah berikutnya

1. **Review** perubahan ini oleh pemilik repository (belum commit/push).
2. Setelah disetujui: commit dan buat tag `v1.1.0-beta.1`.
3. Buat project Firebase, jalankan `flutterfire configure`, tambahkan
   `google-services.json` (jangan masukkan kredensial sensitif ke repository).
4. Build ulang dengan konfigurasi Firebase, lalu unggah AAB ke Internal testing
   (atau APK ke App Distribution); catat daftar tester dan versi.
5. Instal build Firebase di perangkat uji, picu event dan error non-fatal.
6. Verifikasi dashboard Crashlytics/Analytics dengan versi `1.1.0 (2)`, lalu isi
   bukti dashboard yang asli.
7. Uji di lebih dari satu perangkat/OS; kumpulkan crash-free sessions/users.
8. Konfigurasi keystore produksi sebelum publikasi.
9. Perluas distribusi hanya jika gerbang keputusan di 7.1 terpenuhi.

---

## 12. Referensi

- Flutter — build & release Android:
  <https://docs.flutter.dev/deployment/android>
- Flutter — versioning:
  <https://docs.flutter.dev/deployment/android#versioning-the-app>
- FlutterFire — overview & `flutterfire configure`:
  <https://firebase.flutter.dev/docs/overview>
- Firebase Crashlytics untuk Flutter:
  <https://firebase.flutter.dev/docs/crashlytics/overview>
- Firebase Analytics untuk Flutter:
  <https://firebase.flutter.dev/docs/analytics/overview>
- Play Console — internal testing:
  <https://support.google.com/googleplay/android-developer/answer/9845334>
- Firebase App Distribution:
  <https://firebase.google.com/docs/app-distribution>
- Crashlytics — custom logs & non-fatal:
  <https://firebase.google.com/docs/crashlytics/customize-crash-reports>
