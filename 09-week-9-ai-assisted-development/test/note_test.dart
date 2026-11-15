import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/data/providers.dart';
import 'package:week5_offline_notes/data/repositories/note_repository.dart';
import 'package:week5_offline_notes/domain/usecases/search_notes.dart';

class FakeNoteRepository implements NoteRepository {
  FakeNoteRepository({this.items = const [], this.throwError = false});

  final List<Note> items;
  final bool throwError;

  @override
  Future<List<Note>> fetchNotes() async {
    if (throwError) throw Exception('db locked (simulasi)');
    return items;
  }

  @override
  Future<List<Note>> searchNotes(String query) async {
    if (throwError) throw Exception('db locked (simulasi)');
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return items;
    return items
        .where((n) => n.title.toLowerCase().contains(trimmed))
        .toList();
  }

  @override
  Future<Note?> getNoteById(int id) async {
    return items.cast<Note?>().firstWhere(
          (n) => n?.id == id,
          orElse: () => null,
        );
  }

  @override
  Future<Note> addNote({required String title, String body = ''}) async {
    final note = Note(
      id: items.length + 1,
      title: title,
      body: body,
      updatedAt: DateTime.now(),
      dirty: true,
    );
    items.add(note);
    return note;
  }

  @override
  Future<void> deleteNote(int id) async {
    items.removeWhere((n) => n.id == id);
  }

  @override
  Future<int> countDirty() =>
      Future.value(items.where((n) => n.dirty).length);

  @override
  Future<void> markAllSynced() async {}
}

void main() {
  test('fromMap aman terhadap field yang hilang', () {
    final note = Note.fromMap({'title': 'Belanja'});
    expect(note.title, 'Belanja');
    expect(note.body, '');
    expect(note.dirty, isFalse);
  });

  test('flag dirty bertahan pada serialisasi', () {
    final note = Note(
      title: 'a',
      updatedAt: DateTime(2026, 9, 18),
      dirty: true,
    );
    final restored = Note.fromMap(note.toMap());
    expect(restored.dirty, isTrue);
  });

  test('provider sukses dengan repository palsu', () async {
    final container = ProviderContainer(
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(items: [
            Note(title: 'Tes', updatedAt: DateTime.now()),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);
    final notes = await container.read(notesProvider.future);
    expect(notes.length, 1);
    expect(notes.first.title, 'Tes');
  });

  test('provider error dengan repository palsu', () async {
    final container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        noteRepositoryProvider.overrideWithValue(
          FakeNoteRepository(throwError: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    await expectLater(
      container.read(notesProvider.future),
      throwsA(isA<Exception>()),
    );
  });

  test('SearchNotes use case mengembalikan catatan yang cocok dengan query', () async {
    final repo = FakeNoteRepository(items: [
      Note(title: 'Catatan Kuliah', updatedAt: DateTime.now()),
      Note(title: 'Daftar Belanja', updatedAt: DateTime.now()),
      Note(title: 'Tugas Mobile', updatedAt: DateTime.now()),
    ]);
    final useCase = SearchNotes(repo);

    final results = await useCase('Belanja');
    expect(results.length, 1);
    expect(results.first.title, 'Daftar Belanja');

    final emptyResults = await useCase('Tidak Ada');
    expect(emptyResults, isEmpty);
  });

  final list = [
    Note(title: 'Belanja Mingguan', updatedAt: DateTime.now()),
    Note(title: 'BELANJA Bulanan', updatedAt: DateTime.now()),
    Note(title: 'Kuliah Pemrograman Mobile', updatedAt: DateTime.now()),
  ];

  test('filter abaikan huruf besar/kecil', () {
    expect(filterNotes(list, 'belanja'), hasLength(2));
  });

  test('query tak cocok kembalikan kosong', () {
    expect(filterNotes(list, 'zzz-tak-ada'), isEmpty);
  });
}
