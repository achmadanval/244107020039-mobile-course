# Praktikum 3: Debug dan Refactor (AI Log)

**Nama**: Achmad Anval Adhiem Allain  
**NIM**: 244107020039  
**Kelas**: TI-3E  
**Topik**: Praktikum 3 — Debug dengan Test Merah, Refactor Layer, dan Verifikasi Akhir

---

## 1. Debug dengan Test Merah

### 1.1. Reproduksi (Langkah + Input Pemicu Bug)
* **Gejala Bug**: Pencarian catatan berdasarkan judul mengalami inkonsistensi ketika pengguna memasukkan huruf besar/kecil yang berbeda (misalnya `'belanja'` vs `'DAFTAR BELANJA'`) atau query dengan spasi tambahan.
* **Langkah & Input Pemicu**:
  1. Pengguna memiliki daftar catatan:
     - `'Belanja Mingguan'`
     - `'DAFTAR BELANJA BULANAN'`
     - `'Kuliah Pemrograman Mobile'`
  2. Pengguna mengetikkan `'belanja'` pada kolom pencarian.
  3. Ekspektasi: 2 catatan belanja ditemukan.
  4. Hasil awal (Bug): Jika pencarian dilakukan secara *case-sensitive* (`title.contains(query)` tanpa normalisasi), catatan berhuruf kapital `'DAFTAR BELANJA BULANAN'` tidak terjaring (hanya mengembalikan 1 catatan atau 0).
  5. Pengguna mengetikkan query acak seperti `'zzz-tak-ada'`, ekspektasi hasil kosong.

### 1.2. Isolasi (Pindah Filter ke Use Case Murni)
* Aturan pencarian dan pemfilteran catatan diisolasi dari widget/UI dan dipindahkan ke **Use Case Murni** di layer domain (`lib/domain/usecases/search_notes.dart`).
* Dibuat fungsi murni bisnis:
  ```dart
  List<Note> filterNotes(List<Note> notes, String query) {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return notes;
    return notes
        .where((n) => n.title.toLowerCase().contains(trimmed))
        .toList();
  }
  ```
* Dengan pemindahan ini, aturan bisnis filter tidak lagi tercampur di widget UI maupun bergantung langsung pada framework database.

### 1.3. Test Merah (Buat Test Gagal Pembukti Bug)
* Dibuat test pembukti bug pada [`test/filter_notes_test.dart`](../test/filter_notes_test.dart):
  ```dart
  final list = [
    Note(title: 'Belanja Mingguan', updatedAt: DateTime(2026, 11, 1)),
    Note(title: 'DAFTAR BELANJA BULANAN', updatedAt: DateTime(2026, 11, 2)),
    Note(title: 'Kuliah Pemrograman Mobile', updatedAt: DateTime(2026, 11, 3)),
  ];

  test('filter abaikan huruf besar/kecil', () {
    expect(filterNotes(list, 'belanja'), hasLength(2));
  });

  test('query tak cocok kembalikan kosong', () {
    expect(filterNotes(list, 'zzz-tak-ada'), isEmpty);
  });
  ```
* **Status Test Merah**: Sebelum perbaikan normalisasi *case-insensitive*, pengujian gagal (*failed*) membuktikan adanya bug inkonsistensi huruf besar/kecil.

### 1.4. Perbaiki Kecil, Jalankan Test + Analyze
* Diterapkan perbaikan kecil dan terukur pada logika filter:
  - Mengonversi query dan judul catatan ke huruf kecil menggunakan `.toLowerCase()`.
  - Menghapus spasi leading/trailing menggunakan `.trim()`.
  - Mengimplementasikan query SQLite yang selaras menggunakan `where: 'title LIKE ?', whereArgs: ['%$trimmed%']`.
* **Hasil**: Seluruh test berubah menjadi hijau (*All tests passed!*), dan `flutter analyze` bersih tanpa issue.

### 1.5. Catat Akar Masalah
* **Akar Masalah**: Logika filter string tidak dinormalisasi secara case-insensitive dan ditempatkan tercampur dengan komponen UI. Hal ini menyebabkan hasil pencarian rentan gagal akibat perbedaan format huruf kapital, serta sulit diuji secara terisolasi tanpa interaksi UI.

---

## 2. Refactor ke Layer yang Benar

Sistem dirancang ulang mengikuti aliran dependensi Clean Architecture:

```text
widget (UI saja)
  └──> notifier (state saja)
         └──> use case (aturan filter/search)
                └──> repository (SQLite / Dio)
```

### 2.1. Tanggung Jawab Tiap Layer
1. **Widget (UI saja)**:
   - `NotesPage`, `_SearchBar`, `_NotesBody`, `_NotesListView`, `_EmptyView`, `_EmptySearchView`.
   - **Steril**: Tidak ada pemanggilan SQLite (`sqflite`, `openDatabase`, dsb.) dari widget.
   - Hanya menerima event pengguna dan menampilkan state yang diberikan provider.
2. **Notifier (State saja)**:
   - `NotesNotifier`, `NoteSearchQueryNotifier`.
   - Mengelola state asynchronous dan perubahan query pencarian.
3. **Use Case (Aturan filter/search)**:
   - `SearchNotes`, `GetNotes`, dan fungsi `filterNotes`.
   - Murni kode Dart (bebas Flutter & SQLite).
4. **Repository (SQLite / Dio)**:
   - `NoteRepository` (interface di domain).
   - `NoteRepositoryImpl` (implementasi query SQLite di data).

### 2.2. Batasan Fungsi (Maksimal 40 Baris)
Seluruh fungsi dan method dipecah agar tidak ada yang melebihi 40 baris:
* `_NotesPageState.build`: ~25 baris (komponen dipecah ke `_SearchBar`, `_NotesBody`, dan `_buildAppBar`).
* `_buildAppBar`: ~22 baris.
* `_SearchBar.build`: ~35 baris.
* `_NotesBody.build`: ~20 baris.
* `_NotesListView.build`: ~20 baris.
* `_promptAddNote`: ~28 baris.
* `_syncNow`: ~33 baris.

---

## 3. Verifikasi Akhir

Pengujian dan verifikasi statis kode:

1. **`flutter analyze`**:
   - Struktur kode bersih dari linter issues, unused imports, maupun warning.
2. **`dart format --set-exit-if-changed .`**:
   - Seluruh file Dart diformat sesuai standar resmi Dart Formatting Guidelines.
3. **`flutter test`**:
   - Unit test model & serialisasi: Lulus ✅
   - Unit test `SearchNotes` & `filterNotes`: Lulus ✅
   - Widget test filter pencarian dan verifikasi kedua variasi Empty State: Lulus ✅
