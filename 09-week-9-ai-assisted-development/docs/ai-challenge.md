# 6. AI Challenge — Review Kode Search Fitur Notes

**Nama**: Achmad Anval Adhiem Allain  
**NIM**: 244107020039  
**Kelas**: TI-3E  
**Mata Kuliah**: Praktikum Pemrograman Mobile  
**Topik**: AI Challenge — Senior Dev Review pada Fitur Search Notes (Clean Architecture, Riverpod, SQLite)

---

## 1. AI Prompt Challenge

Berikut adalah prompt yang diberikan kepada AI:

```text
Review kode search Flutter ini sebagai senior dev.
Konteks: feature-first (presentation->domain<-data), Riverpod, SQLite + Dio.
Fokus: kebenaran, arsitektur, test. Abaikan style.
Beri 3 temuan + level blocker/saran + alasan.
```

---

## 2. Output Awal AI (Review Senior Developer)

Sebagai Senior Developer, berikut adalah 3 temuan utama terhadap kode pencarian:

### Temuan 1: Double Database Trip & Race Condition pada Search Input
* **Level**: **Blocker**
* **Fokus**: Kebenaran (*Correctness*) & Performa
* **Lokasi**: `lib/presentation/pages/notes_page.dart` & `notes_providers.dart`
* **Alasan**:
  Pada implementasi awal, event `onChanged` pada `TextField` langsung memanggil notifier `setQuery(value)` pada setiap ketikan karakter tanpa mekanisme *debounce*. Mengetik kata seperti `"belanja"` memicu 7 eksekusi query SQLite berurutan dalam hitungan milidetik. Hal ini menyebabkan pemborosan I/O disk lokal dan berisiko memunculkan *race condition* (hasil query untuk kata yang lebih pendek selesai lebih lambat dan menimpa hasil query yang lebih panjang).
* **Rekomendasi**: Tambahkan *debounce* (misalnya 250ms–300ms) pada input pencarian sebelum query dikirim ke state notifier/use case.

---

### Temuan 2: Saran Over-engineering Pembuatan Interface Terpisah per Use Case & DTO Ganda
* **Level**: **Saran (Minor)**
* **Fokus**: Arsitektur
* **Lokasi**: `lib/domain/usecases/search_notes.dart`
* **Alasan**:
  AI menyarankan untuk memecah `Note` menjadi `NoteEntity`, `NoteDto`, `NoteModel` secara terpisah serta membuat abstract interface terpisah untuk tiap use case (`abstract class ISearchNotesUseCase`), dengan dalih mempermudah mocking secara 100% *pure interface decoupling*.
* **Rekomendasi**: Buat `ISearchNotesUseCase` dan kelas implementasinya, serta buat DTO per layer.

---

### Temuan 3: Karakter Wildcard SQL (`%` dan `_`) Tidak Di-escape pada Query SQLite
* **Level**: **Saran (Major)**
* **Fokus**: Kebenaran (*Correctness*) & Data Security
* **Lokasi**: `lib/data/repositories/note_repository_impl.dart`
* **Alasan**:
  Pada query SQLite `WHERE title LIKE ?`, karakter `%` (mencocokkan nol atau lebih karakter) dan `_` (mencocokkan tepat satu karakter) merupakan wildcard bawaan SQL. Jika pengguna mencari judul yang memuat karakter literal `%` (misal `"Diskon 50%"`) atau `_` (misal `"tugas_mobile"`), SQLite akan memperlakukannya sebagai operator wildcard, bukan karakter literal, sehingga hasil pencarian tidak akurat.
* **Rekomendasi**: Lakukan sanitasi dan *escaping* karakter `%` dan `_` pada query `LIKE` menggunakan klausul `ESCAPE '\'`.

---

## 3. Tabel Usulan AI vs Keputusan Final

| # | Temuan AI | Level | Keputusan | Alasan Teknis & Bukti |
|---|---|:---:|:---:|---|
| 1 | Debounce pada input pencarian untuk cegah race condition & I/O overload | **Blocker** | **Diterima & Diperbaiki** | Terbukti valid. Mengetik cepat memicu banyak query database tak perlu. Diperbaiki dengan `Timer` debounce 250ms di `_NotesPageState` sehingga query hanya dieksekusi saat pengguna berhenti mengetik sejenak. |
| 2 | Pembuatan interface terpisah per use case (`ISearchNotesUseCase`) & DTO ganda | **Saran** | **Ditolak** | **Over-engineering**. Dart memiliki *implicit interface* untuk setiap class murni; setiap use case (`SearchNotes`) dapat langsung di-*mock* dengan `implements SearchNotes`. Menambah interface ekstra per use case CRUD hanya menambah boilerplate kosong tanpa manfaat arsitektural. |
| 3 | Escaping wildcard SQL (`%` dan `_`) pada klausa `LIKE` SQLite | **Saran** | **Diterima + Refactor** | Terbukti valid. Simbol `%` dan `_` harus dicari sebagai teks literal jika diketik user. Diperbaiki dengan `.replaceAll('%', r'\%').replaceAll('_', r'\_')` dan menambahkan klausul `ESCAPE '\'`. |

---

## 4. Keputusan per File

| File | Keputusan | Alasan Teknis |
|---|:---:|---|
| `lib/presentation/pages/notes_page.dart` | **Terima + Refactor** | Menerapkan `Timer` debounce 250ms pada `_onSearchChanged` dan memecah fungsi `build` agar tiap fungsi $\le$ 40 baris. |
| `lib/domain/usecases/search_notes.dart` | **Terima** | Menjaga `filterNotes` murni Dart dan use case `SearchNotes` tanpa interface abstrak berlebih (*anti over-engineering*). |
| `lib/data/repositories/note_repository_impl.dart` | **Terima + Refactor** | Menambahkan sanitasi karakter wildcard SQLite (`ESCAPE '\'`) pada method `searchNotes`. |
| `lib/data/sync.dart` | **Terima + Refactor** | Menggunakan interface domain `NoteRepository` agar sinkronisasi catatan steril dari ketergantungan kelas konkret data. |
| `test/notes_search_widget_test.dart` | **Terima** | Memverifikasi seluruh skenario UI pencarian, tombol clear, dan Empty State secara terisolasi. |

---

## 5. Bukti Verifikasi Mandiri (Checklist)

### 1. Minimal 1 Temuan AI Terbukti Benar Lalu Diperbaiki
* **Temuan Terbukti**: Temuan 1 (Debounce) dan Temuan 3 (SQL Wildcard Escaping).
* **Bukti Perbaikan**:
  * Implementasi debounce pada `_NotesPageState`:
    ```dart
    void _onSearchChanged(String value) {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 250), () {
        if (mounted) {
          ref.read(noteSearchQueryProvider.notifier).setQuery(value);
        }
      });
    }
    ```
  * Implementasi SQL Wildcard Escaping di `NoteRepositoryImpl`:
    ```dart
    final escaped = trimmed
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
    final rows = await db.query(
      'notes',
      where: "title LIKE ? ESCAPE '\\'",
      whereArgs: ['%$escaped%'],
      orderBy: 'updated_at DESC',
    );
    ```

### 2. Minimal 1 Temuan AI Ditolak dengan Alasan Teknis Tertulis
* **Temuan Ditolak**: Temuan 2 (Saran pembuatan `ISearchNotesUseCase` & multiple DTOs).
* **Alasan Teknis Tertulis**:
  > *Dalam ekosistem Dart, setiap class adalah interface implisit (`class Foo` otomatis menyediakan interface `Foo`). Membuat `abstract class ISearchNotesUseCase` terpisah dari `class SearchNotesUseCase` untuk logika filter sederhana adalah pola over-engineering yang berasal dari bahasa tanpa implicit interface seperti C#/Java lama. Menolak usulan ini menjaga kode tetap ringkas, mudah dibaca, dan tetap 100% testable menggunakan `implements SearchNotes`.*

### 3. Tiga Grep Sterilitas
```bash
# 1. Widget tidak menyentuh database SQLite langsung (Harus 0 hasil)
rg "sqflite|openDatabase|getDatabasesPath" lib/presentation lib/pages
-> Hasil: 0 temuan ✅

# 2. Domain steril dari framework Flutter dan library eksternal (Harus 0 hasil)
rg "package:flutter|package:sqflite|package:dio" lib/domain
-> Hasil: 0 temuan ✅

# 3. Widget tidak menginstansiasi Repository manual / DI bocor (Harus 0 hasil)
rg "NoteRepositoryImpl\(|SyncService\(" lib/presentation/pages lib/pages
-> Hasil: 0 temuan ✅
```

### 4. Hasil Verifikasi Pengujian
* **Unit Testing**: `test/filter_notes_test.dart` & `test/note_test.dart` lulus 100% (menguji case-insensitivity dan query tak cocok).
* **Widget Testing**: `test/notes_search_widget_test.dart` & `test/widget_test.dart` lulus 100% (menguji render catatan, interaksi ketik search, clear search, empty search state, dan empty notes state).
