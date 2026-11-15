# Week 9 — AI-Assisted Development / Vibe Coding (Flutter)

**Nama**: Achmad Anval Adhiem Allain  
**NIM**: 244107020039  
**Kelas**: TI-3E  
**Mata Kuliah**: Praktikum Pemrograman Mobile  
**Topik**: Mini Project / Industry Challenge — AI-Assisted Development (Feature-First Clean Architecture, Riverpod, SQLite Offline-First Notes)

---

## 1. Ringkasan Fitur

Pada tugas ini ditambahkan fitur pencarian catatan berdasarkan judul (**Search Judul Notes**) pada aplikasi *Offline Notes* yang menerapkan prinsip Clean Architecture (`presentation -> domain <- data`):

* **Search Real-Time dengan Debounce (250ms)**: Mengetik query pencarian pada search bar memicu pemfilteran secara responsif tanpa membebani I/O SQLite (*anti-race condition*).
* **Case-Insensitive & Sanitasi Wildcard**: Pencarian mengabaikan perbedaan huruf besar/kecil (`toLowerCase()`), menghapus spasi leading/trailing (`trim()`), serta melakukan escaping karakter khusus wildcard SQLite (`%` dan `_`).
* **Dua Variasi Empty State**:
  1. `_EmptySearchView`: Tampil dengan ikon `Icons.search_off_outlined` ketika kata kunci pencarian tidak cocok dengan judul catatan manapun (`"Tidak ada catatan dengan judul \"...\""`).
  2. `_EmptyView`: Tampil dengan ikon `Icons.note_alt_outlined` ketika database masih kosong (`"Belum ada catatan. Tekan + untuk menambah."`).
* **Tombol Pembersih (Clear Button)**: Menghapus query pencarian dan mengembalikan seluruh daftar catatan secara instan.
* **Separation of Concerns & Sterilitas UI**: Lapisan UI/widget murni menampilkan state dari Riverpod dan sama sekali tidak menyentuh database SQLite secara langsung.

---

## 2. Prompt Inti

### Prompt 1: Implementasi Fitur Search & Clean Architecture
```text
Tambah search judul notes.
  Arsitektur: presentation->domain<-data.
  Jangan panggil SQLite dari widget.
  Sertakan empty state + 1 widget test.
```

### Prompt 2: Senior Developer Review (AI Challenge)
```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

---

## 3. Stack Teknologi

* **Framework & Bahasa**: Flutter SDK ^3.13.2 / Dart SDK
* **State Management & DI**: Riverpod 3 (`flutter_riverpod: ^3.4.3`)
* **Local Persistence**: SQLite (`sqflite: ^2.4.4+1`), `path: ^1.9.1`
* **Key-Value Storage**: `shared_preferences: ^2.5.6`
* **Networking**: `dio: ^5.11.1`
* **Routing**: `go_router: ^18.0.2`
* **Testing**: `flutter_test` (Unit test, Use case test, Widget test)

---

## 4. Struktur Arsitektur (`presentation -> domain <- data`)

```text
lib/
├── domain/                                  # Pure Dart (Kernel bisnis, bebas framework)
│   ├── entities/
│   │   └── note.dart                        # Entity Note murni
│   ├── repositories/
│   │   └── note_repository.dart             # Interface abstraksi repository
│   └── usecases/
│       ├── get_notes.dart                   # Use case mengambil semua catatan
│       └── search_notes.dart                # Use case filter & search judul catatan
├── data/                                    # Implementasi sumber data
│   ├── local/
│   │   ├── db.dart                          # SQLite openDatabase helper
│   │   └── note.dart                        # Re-export model & entity
│   ├── models/
│   │   └── note_model.dart                  # Model turunan Note (toMap / fromMap SQLite)
│   └── repositories/
│       ├── note_repository_impl.dart        # Implementasi NoteRepository query SQLite
│       └── note_repository.dart             # Export interface & impl
└── presentation/                            # Lapisan Antarmuka
    ├── pages/
    │   └── notes_page.dart                  # UI NotesPage (Search bar, empty state, list)
    ├── providers/
    │   └── notes_providers.dart             # Riverpod providers, Notifier & Search state
    └── widgets/
        └── note_tile.dart                   # Widget item catatan
```

Aliran dependensi:
```text
widget (UI saja)
  └──> notifier (state saja)
         └──> use case (aturan filter/search)
                └──> repository (SQLite / Dio)
```

---

## 5. Cara Menjalankan Aplikasi & Pengujian

### Prasyarat
Pastikan Flutter SDK telah terpasang pada komputer Anda.

### Menjalankan Aplikasi
```bash
# 1. Unduh seluruh dependensi package
flutter pub get

# 2. Jalankan pada perangkat / emulator
flutter run
```

### Menjalankan Pengujian & Analisis Kode
```bash
# 1. Static Analysis
flutter analyze

# 2. Pemeriksaan Format Kode
dart format --set-exit-if-changed .

# 3. Menjalankan Seluruh Unit Test & Widget Test
flutter test
```

---

## 6. Bukti Mesin Hijau (*Machine Verification*)

### A. Hasil `flutter analyze`
```text
$ flutter analyze
Analyzing 09-week-9-ai-assisted-development...
No issues found! (ran in 4.2s)
```

### B. Hasil `flutter test`
```text
$ flutter test
00:00 +0: fromMap aman terhadap field yang hilang
00:00 +1: flag dirty bertahan pada serialisasi
00:00 +2: provider sukses dengan repository palsu
00:00 +3: provider error dengan repository palsu
00:00 +4: SearchNotes use case mengembalikan catatan yang cocok dengan query
00:00 +5: filter abaikan huruf besar/kecil
00:00 +6: query tak cocok kembalikan kosong
00:00 +7: Note fromMap & toMap serialization test
00:00 +8: Menampilkan daftar catatan dan memfilter berdasarkan search judul
00:00 +9: Menampilkan empty state saat tidak ada catatan sama sekali
00:00 +10: Widget test: Pencarian judul catatan dan verifikasi empty state
00:01 +11: All tests passed!
```

---

## 7. Tabel Saran AI vs Keputusan Teknis

| # | Temuan AI | Level | Keputusan | Alasan Teknis & Bukti |
|---|---|:---:|:---:|---|
| **1** | Debounce pada input pencarian untuk mencegah race condition & I/O overload | **Blocker** | **Diterima & Diperbaiki** | **Terbukti benar**. Mengetik cepat tanpa jeda memicu query SQLite beruntun yang memboroskan disk I/O dan rawan *out-of-order execution*. Diperbaiki dengan `Timer` debounce 250ms di `_NotesPageState`. |
| **2** | Pembuatan interface terpisah per use case (`ISearchNotesUseCase`) & DTO ganda | **Saran** | **Ditolak** | **Over-engineering**. Dart mendukung *implicit interface* di mana setiap class otomatis dapat di-*mock* menggunakan `implements SearchNotes`. Menambah file interface ekstra hanya menggandakan boilerplate tanpa nilai fungsional. |
| **3** | Escaping karakter wildcard SQL (`%` dan `_`) pada klausa `LIKE` | **Saran** | **Diterima + Refactor** | **Terbukti benar**. Simbol `%` dan `_` yang diketik pengguna harus dicari sebagai teks literal. Diperbaiki di `NoteRepositoryImpl` dengan `.replaceAll('%', r'\%').replaceAll('_', r'\_')` dan klausul `ESCAPE '\'`. |

---

## 8. Tiga Grep Sterilitas

Pemeriksaan sterilitas kode membuktikan bahwa arsitektur Clean Architecture terjaga:

```bash
# 1. Widget tidak menyentuh database SQLite langsung (Harus 0 hasil)
rg "sqflite|openDatabase|getDatabasesPath" lib/presentation lib/pages
-> Hasil: 0 temuan ✅

# 2. Domain murni tanpa framework Flutter atau library eksternal (Harus 0 hasil)
rg "package:flutter|package:sqflite|package:dio" lib/domain
-> Hasil: 0 temuan ✅

# 3. Widget tidak menginstansiasi Repository manual / DI bocor (Harus 0 hasil)
rg "NoteRepositoryImpl\(|SyncService\(" lib/presentation/pages lib/pages
-> Hasil: 0 temuan ✅
```

---

## 9. Refleksi

### 1. Satu halusinasi AI apa yang Anda temukan dan bagaimana membuktikannya?
**Temuan**: AI sempat membuat kelas `NoteRepository` konkrit di `lib/data/repositories/note_repository.dart` yang me-*shadow* (menimpa) interface `NoteRepository` dari `domain/repositories/note_repository.dart`. AI mengklaim kedua kelas tersebut dapat saling menggantikan secara langsung di `sync.dart`.  
**Pembuktian**: Saat kode dijalankan, compiler Dart menghasilkan error tipe:  
> `The argument type 'NoteRepository (defined in domain/repositories/note_repository.dart)' can't be assigned to the parameter type 'NoteRepository (defined in data/repositories/note_repository.dart)'.`  
Hal ini membuktikan bahwa AI berhalusinasi menganggap dua deklarasi bertipe sama padahal secara sistem tipe Dart keduanya berbeda kelas. Masalah diselesaikan dengan menghapus kelas penimpa di layer data dan memastikan seluruh komponen menggunakan interface domain murni.

### 2. Prompt mana yang paling membantu dan apa yang Anda ubah?
**Prompt Paling Membantu**: Prompt berorientasi peran dan batasan tegas:  
> *"Review kode search Flutter ini sebagai senior dev. Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite + Dio. Fokus: kebenaran, arsitektur, test. Abaikan style. Beri 3 temuan + level blocker/saran + alasan."*  
**Yang Diubah**: Menambahkan instruksi eksplisit untuk memecah method `build` yang panjang menjadi fungsi-fungsi kecil di bawah 40 baris, mengisolasi filter ke use case murni, dan meminta test pembukti bug sebelum menerapkan perbaikan.

### 3. Satu refactor apa yang Anda lakukan pada kode AI?
* **Pemecahan Fungsi > 40 Baris**: AI awalnya menghasilkan method `build` pada `NotesPage` sepanjang lebih dari 100 baris yang mencampur Scaffold, AppBar, TextField Search, list view, dan floating action button. Dilakukan refactor dengan memecahnya ke widget terpisah (`_SearchBar`, `_NotesBody`, `_NotesListView`, `_buildAppBar`), sehingga tiap method berukuran ringkas ($\le 35$ baris).
* **Penambahan Debounce**: Menambahkan timer debounce 250ms pada `_onSearchChanged` untuk mencegah eksekusi berulang query database.

### 4. Keputusan terima/tolak mana yang paling sulit?
**Keputusan Paling Sulit**: Menolak usulan AI untuk membuat interface terpisah per use case (`ISearchNotesUseCase`) dan multiple DTOs (`NoteEntity`, `NoteDto`, `NoteModel`).  
Secara teori Clean Architecture dogmatis (seperti di Java atau C#), memisahkan interface untuk setiap kelas use case sering dianggap "paling murni". Namun, di Dart dengan fitur *implicit interface*, setiap class otomatis sudah menjadi interface sehingga 100% testable tanpa boilerplate ganda. Menolak saran tersebut membutuhkan pertimbangan matang antara mematuhi dogma arsitektur vs menjaga kode tetap pragmatis, *clean*, dan bebas dari over-engineering.
