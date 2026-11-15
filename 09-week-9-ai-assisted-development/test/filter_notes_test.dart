import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/domain/entities/note.dart';
import 'package:week5_offline_notes/domain/usecases/search_notes.dart';

void main() {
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
}
