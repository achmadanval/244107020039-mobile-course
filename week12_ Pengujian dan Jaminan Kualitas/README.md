# Jobsheet #12 - Pengujian dan Jaminan Kualitas

| | |
|---|---|
| Nama | Achmad Anval Adhiem Allain |
| NIM | 244107020039 |
| Kelas | TI-3E |
| Mata kuliah | Pemrograman Mobile |
| Flutter | 3.47.2 (stable) / Dart 3.13.2 |
| Nama package | `week12_pengujian_dan_jaminan_kualitas` |

## 1. Tujuan

1. Menulis pengujian berdasarkan perilaku, bukan sekadar mengejar angka cakupan.
2. Menerapkan pola Arrange-Act-Assert (AAA) dan kasus tepi pada pengujian unit.
3. Menguji kode asinkron serta dependensi memakai repository palsu (fake).
4. Menguji widget untuk keadaan awal, validasi, aksi berhasil, loading, dan error.
5. Menulis dan menjalankan pengujian integrasi untuk alur utama pada perangkat/emulator.
6. Melakukan uji regresi untuk bug validasi judul.
7. Meninjau cakupan pengujian dan memahami keterbatasannya.

## 2. Struktur Folder dan File

```text
week12_ Pengujian dan Jaminan Kualitas/
├── lib/
│   ├── is_valid_task_title.dart          # validasi judul (fungsi murni)
│   ├── task_repository.dart              # abstract interface repository
│   ├── task_service.dart                 # service yang menerima repository
│   ├── in_memory_task_repository.dart    # implementasi repository untuk aplikasi
│   ├── task_list_page.dart               # halaman "Daftar tugas"
│   └── main.dart                         # entry point aplikasi
├── test/
│   ├── is_valid_task_title_test.dart     # unit test + AAA + kasus tepi
│   ├── task_service_test.dart            # unit test dependensi (fake)
│   ├── task_list_page_test.dart          # widget test
│   ├── regression_whitespace_title_test.dart
│   └── support/
│       └── fake_task_repository.dart     # fake repository
├── integration_test/
│   └── app_test.dart                     # pengujian integrasi alur tambah tugas
├── screenshots/                          # bukti output terminal pengujian & analisis
├── pubspec.yaml
└── README.md
```

## 3. Langkah Pengerjaan

### Langkah 1 - Pengujian berdasarkan perilaku

Validator dibuat sebagai fungsi murni agar mudah diuji tanpa widget (`lib/is_valid_task_title.dart`):

```dart
bool isValidTaskTitle(String value) {
  return value.trim().isNotEmpty;
}
```

### Langkah 2 - Pola Arrange, Act, Assert dan kasus tepi

`test/is_valid_task_title_test.dart` mengelompokkan seluruh kasus menggunakan `group('isValidTaskTitle', ...)` dengan pola `// Arrange`, `// Act`, `// Assert`. Kasus tepi yang diuji:

| Kasus tepi | Input | Harapan |
|---|---|---|
| Judul normal | `'Belajar Flutter'` | diterima |
| String kosong | `''` | ditolak |
| Spasi saja | `'     '` | ditolak |
| Tab/newline saja | `'\t\n\t\n'` | ditolak |
| Spasi di awal/akhir, ada teks | `'   Kerjakan laporan   '` | diterima |
| Satu karakter (batas) | `'A'` | diterima |
| Teks panjang | `'Tugas panjang ' * 200` | diterima |

```bash
flutter test test/is_valid_task_title_test.dart
# 00:00 +7: All tests passed!
```

Bukti output: [`screenshots/01-unit-test-output.txt`](screenshots/01-unit-test-output.txt)

### Langkah 3 - Menguji kode asinkron dan dependensi

Akses data dipisahkan lewat `abstract interface class TaskRepository` di `lib/task_repository.dart`, dan `TaskService` (`lib/task_service.dart`) menerima dependency tersebut melalui konstruktor. `FakeTaskRepository` (`test/support/fake_task_repository.dart`) mengembalikan data sukses maupun melempar `Exception` untuk menguji kasus gagal.

Pengujian di `test/task_service_test.dart` memastikan error diteruskan, bukan diubah diam-diam menjadi daftar kosong:

```dart
await expectLater(service.loadTasks(), throwsA(isA<Exception>()));
```

```bash
flutter test test/task_service_test.dart
# 00:00 +3: All tests passed!
```

Bukti output: [`screenshots/02-service-test-output.txt`](screenshots/02-service-test-output.txt)

### Langkah 4 - Pengujian widget

Halaman `TaskListPage` (`lib/task_list_page.dart`) menerima `TaskService` lewat konstruktor agar dapat diuji dengan fake. Kontrol penting diberi `Key`:

- `Key('task-title-field')` untuk input judul.
- `Key('save-task-button')` untuk tombol simpan.
- `Key('task-title-error')`, `Key('task-empty-state')`, `Key('task-loading-indicator')`, dan `Key('task-error-message')` untuk keadaan UI.

Delapan widget test di `test/task_list_page_test.dart` memeriksa:

1. Judul halaman dan keadaan data kosong.
2. Judul kosong menampilkan pesan error dan tidak menambah item.
3. Input valid menambahkan tugas ke daftar dan mengosongkan input field.
4. Data awal dari repository tampil.
5. Indikator loading saat data dimuat (`Completer`, tanpa `Future.delayed`).
6. Pesan error ketika repository gagal.
7. Tombol "Coba lagi" memuat ulang setelah error.
8. Aksi selesai (`TextInputAction.done`) pada keyboard menyimpan tugas.

```bash
flutter test test/task_list_page_test.dart
# 00:01 +8: All tests passed!
```

Bukti output: [`screenshots/03-widget-test-output.txt`](screenshots/03-widget-test-output.txt)

### Langkah 5 - Uji regresi dan pengujian integrasi

#### Uji regresi: judul hanya spasi

`test/regression_whitespace_title_test.dart` memastikan judul berisi spasi saja (`'    '`) tetap ditolak melalui `isValidTaskTitle`, menampilkan `Key('task-title-error')`, dan tidak ditambahkan ke daftar.

```bash
flutter test test/regression_whitespace_title_test.dart
# 00:00 +1: All tests passed!
```

Bukti output: [`screenshots/04-regression-test-output.txt`](screenshots/04-regression-test-output.txt)

#### Pengujian integrasi (`integration_test/app_test.dart`)

Pengujian integrasi menjalankan `app.main()` pada emulator Android `emulator-5554` (`sdk gphone64 x86 64`, Android 14 API 34) dan memverifikasi alur penuh: buka halaman "Daftar tugas" → masukkan `'Tugas integrasi'` → ketuk tombol simpan → tugas muncul dan empty state hilang.

```bash
flutter devices
flutter test integration_test/app_test.dart -d emulator-5554
# Running Gradle task 'assembleDebug'... 108.7s
# Built build\app\outputs\flutter-apk\app-debug.apk
# 00:16 +1: All tests passed!
```

Bukti output: [`screenshots/07-devices-output.txt`](screenshots/07-devices-output.txt), [`screenshots/08-integration-test-output.txt`](screenshots/08-integration-test-output.txt)

### Langkah 6 - Verifikasi menyeluruh (`flutter test`, `flutter analyze`, `dart format`)

```bash
flutter test --coverage
# 00:08 +19: All tests passed!

flutter analyze
# No issues found! (ran in 9.2s)

dart format --output=none --set-exit-if-changed lib test integration_test
# Formatted 12 files (0 changed) in 0.02 seconds.
```

Tidak ada kegagalan test yang disebabkan urutan test, data bersama, atau ketergantungan jaringan karena setiap test membuat repository/fake sendiri dan bebas state global.

Bukti output: [`screenshots/05-flutter-test-coverage-output.txt`](screenshots/05-flutter-test-coverage-output.txt), [`screenshots/06-flutter-analyze-output.txt`](screenshots/06-flutter-analyze-output.txt), [`screenshots/09-format-check-output.txt`](screenshots/09-format-check-output.txt)

### Langkah 7 - Cakupan pengujian

Ringkasan dari `coverage/lcov.info` setelah `flutter test --coverage` (`19` test lulus):

```text
Per-file coverage:
lib\is_valid_task_title.dart : 2/2 (100.0%)
lib\task_service.dart : 3/3 (100.0%)
lib\task_list_page.dart : 69/69 (100.0%)

TOTAL: 74/74 (100.00%)
```

Bukti ringkasan: [`screenshots/10-coverage-summary.txt`](screenshots/10-coverage-summary.txt)

## 4. Tabel Skenario Pengujian

| No | Skenario | Jenis | Input | Hasil yang diharapkan | Status |
|---:|---|---|---|---|---|
| 1 | Judul berisi teks diterima | Unit | `'Belajar Flutter'` | `true` | Lulus |
| 2 | Judul kosong ditolak | Unit | `''` | `false` | Lulus |
| 3 | Spasi saja ditolak | Unit (kasus tepi) | `'     '` | `false` | Lulus |
| 4 | Tab/newline saja ditolak | Unit (kasus tepi) | `'\t\n\t\n'` | `false` | Lulus |
| 5 | Spasi awal/akhir dengan teks diterima | Unit (kasus tepi) | `'   Kerjakan laporan   '` | `true` | Lulus |
| 6 | Satu karakter diterima | Unit (batas) | `'A'` | `true` | Lulus |
| 7 | Teks panjang diterima | Unit (batas) | `'Tugas panjang ' * 200` | `true` | Lulus |
| 8 | Service meneruskan data | Unit dependensi | `['Belajar', 'Mengerjakan']` | daftar sama | Lulus |
| 9 | Repository kosong | Unit dependensi | `[]` | daftar kosong | Lulus |
| 10 | Error repository diteruskan | Unit dependensi (kegagalan) | `Exception` | `throwsA` | Lulus |
| 11 | Tampilan awal + data kosong | Widget | repository kosong | judul, key, empty state | Lulus |
| 12 | Input tidak valid | Widget | `''` lalu tap | pesan error, item tidak bertambah | Lulus |
| 13 | Input valid | Widget | `'Belajar Flutter'` | teks muncul, field kosong | Lulus |
| 14 | Data awal repository | Widget | `['Tugas A', 'Tugas B']` | 2 `ListTile` | Lulus |
| 15 | Indikator loading | Widget | `Completer` tertunda | spinner muncul lalu hilang | Lulus |
| 16 | Pesan error | Widget | repository melempar error | teks `"Gagal memuat tugas"` | Lulus |
| 17 | Tombol coba lagi | Widget | gagal sekali lalu sukses | data tampil, 2 panggilan | Lulus |
| 18 | Simpan lewat keyboard | Widget | teks + aksi `done` | item masuk daftar | Lulus |
| 19 | Regresi judul spasi | Widget regresi | `'    '` | error, tidak masuk daftar | Lulus |
| 20 | Alur tambah tugas end-to-end | Integrasi | `'Tugas integrasi'` | teks muncul di daftar | Lulus |

## 5. Ringkasan Hasil Perintah

| Perintah | Hasil |
|---|---|
| `flutter pub get` | `Got dependencies!` |
| `flutter test test/is_valid_task_title_test.dart` | 7 test lulus |
| `flutter test test/task_service_test.dart` | 3 test lulus |
| `flutter test test/task_list_page_test.dart` | 8 test lulus |
| `flutter test test/regression_whitespace_title_test.dart` | 1 test lulus |
| `flutter test --coverage` | 19 test lulus (74/74 baris terukur, 100.00%) |
| `flutter test integration_test/app_test.dart -d emulator-5554` | 1 test integrasi lulus (`00:16 +1: All tests passed!`) |
| `flutter analyze` | `No issues found!` |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | `Formatted 12 files (0 changed)` |

## 6. Temuan yang Belum Terselesaikan

1. **Cakupan unit/widget tidak mengukur `main.dart` dan `in_memory_task_repository.dart`.** Kedua file tersebut hanya dieksekusi oleh `integration_test/app_test.dart`, sehingga tidak muncul di `coverage/lcov.info` milik `flutter test --coverage`.
2. **Tugas baru hanya tersimpan di state halaman.** Sesuai kontrak `TaskRepository` saat ini yang hanya memiliki `getTasks()`, item yang ditambahkan pengguna belum disimpan ke penyimpanan persisten sehingga akan hilang saat aplikasi dimulai ulang.
3. **Laporan HTML cakupan tidak dibuat** karena utilitas `genhtml`/`lcov` tidak tersedia secara bawaan di Windows; persentase dihitung langsung dari `coverage/lcov.info`.

## 7. Jawaban Refleksi

### 7.1 Bug apa yang paling mungkin terlewat tanpa pengujian yang Anda tulis?

Bug validasi judul yang hanya berisi spasi (`'    '`). Jika validasi hanya mengecek `rawTitle.isEmpty`, input spasi lolos ke daftar tugas. Unit test `isValidTaskTitle('     ')` dan widget test regresi menangkap kasus ini. Selain itu, kesalahan penanganan error di `TaskService` (mengubah error repository menjadi list kosong secara diam-diam) juga tertangkap oleh pengujian `throwsA(isA<Exception>())`.

### 7.2 Bagian mana yang perlu fake, dan bagaimana fake itu membuat pengujian lebih konsisten?

`TaskRepository` perlu di-fake karena mewakili sumber data asinkron yang pada aplikasi nyata bisa bergantung pada penyimpanan lokal atau jaringan. Dengan `FakeTaskRepository`, `_PendingTaskRepository` (memakai `Completer`), dan `_FailOnceTaskRepository`, pengujian dapat memaksa skenario sukses, kosong, loading tertunda, gagal total, dan gagal sementara secara deterministik tanpa jaringan maupun `Future.delayed`.

### 7.3 Apa perbedaan nilai yang diberikan pengujian widget dan pengujian integrasi pada fitur Anda?

Pengujian widget cepat, terisolasi, dan memberi kendali penuh atas setiap state UI (`empty`, `loading`, `error`, `retry`, validasi input, dan aksi keyboard) memakai fake repository. Pengujian integrasi berjalan lebih lambat di emulator nyata (`emulator-5554`), tetapi memverifikasi bahwa `main()`, `TaskApp`, `InMemoryTaskRepository`, dan `TaskListPage` terhubung dengan benar secara end-to-end.

## 8. Kesimpulan

Seluruh suite pengujian pada `week12_ Pengujian dan Jaminan Kualitas` telah diverifikasi dan berjalan hijau: 19 test unit/widget/regresi lulus dengan cakupan 100% atas file terukur (74/74 baris), 1 test integrasi lulus di emulator Android (`emulator-5554`), `flutter analyze` bersih tanpa isu, dan format Dart sesuai.
