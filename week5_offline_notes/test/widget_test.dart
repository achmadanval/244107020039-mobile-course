import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/data/local/note.dart';
import 'package:week5_offline_notes/domain/entities/note.dart';
import 'package:week5_offline_notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/presentation/providers/notes_providers.dart';

class _FakeNoteRepoForTest implements NoteRepository {
  _FakeNoteRepoForTest(this.notes);

  final List<Note> notes;

  @override
  Future<List<Note>> fetchNotes() async => notes;

  @override
  Future<List<Note>> searchNotes(String query) async {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return notes;
    return notes
        .where((n) => n.title.toLowerCase().contains(trimmed))
        .toList();
  }

  @override
  Future<Note?> getNoteById(int id) async => null;

  @override
  Future<Note> addNote({required String title, String body = ''}) async {
    return Note(title: title, updatedAt: DateTime.now());
  }

  @override
  Future<void> deleteNote(int id) async {}

  @override
  Future<int> countDirty() async => 0;

  @override
  Future<void> markAllSynced() async {}
}

void main() {
  test('Note fromMap & toMap serialization test', () {
    final now = DateTime.now();
    final note = Note(
      id: 1,
      title: 'Judul Catatan',
      body: 'Isi catatan',
      updatedAt: now,
      dirty: true,
    );
    final map = note.toMap();
    final parsed = Note.fromMap(map);

    expect(parsed.id, 1);
    expect(parsed.title, 'Judul Catatan');
    expect(parsed.body, 'Isi catatan');
    expect(parsed.dirty, true);
  });

  testWidgets('Widget test: Pencarian judul catatan dan verifikasi empty state',
      (tester) async {
    final repo = _FakeNoteRepoForTest([
      Note(id: 1, title: 'Catatan Belajar', body: 'Flutter Riverpod', updatedAt: DateTime.now()),
      Note(id: 2, title: 'Rencana Harian', body: 'Kuliah & Olahraga', updatedAt: DateTime.now()),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noteRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: NotesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verifikasi catatan muncul
    expect(find.text('Catatan Belajar'), findsOneWidget);
    expect(find.text('Rencana Harian'), findsOneWidget);

    // Cari judul yang cocok
    final searchInput = find.byKey(const ValueKey('search_notes_field'));
    await tester.enterText(searchInput, 'Belajar');
    await tester.pumpAndSettle();

    expect(find.text('Catatan Belajar'), findsOneWidget);
    expect(find.text('Rencana Harian'), findsNothing);

    // Cari judul yang tidak cocok -> Empty State pencarian muncul
    await tester.enterText(searchInput, 'TidakKetemu');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('empty_search_state')), findsOneWidget);
    expect(find.text('Tidak ada catatan dengan judul "TidakKetemu"'), findsOneWidget);
    expect(find.byIcon(Icons.search_off_outlined), findsOneWidget);
  });
}
