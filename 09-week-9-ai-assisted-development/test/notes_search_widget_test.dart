import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week5_offline_notes/domain/entities/note.dart';
import 'package:week5_offline_notes/domain/repositories/note_repository.dart';
import 'package:week5_offline_notes/presentation/pages/notes_page.dart';
import 'package:week5_offline_notes/presentation/providers/notes_providers.dart';

class FakeWidgetNoteRepository implements NoteRepository {
  FakeWidgetNoteRepository(this.notes);

  final List<Note> notes;

  @override
  Future<List<Note>> fetchNotes() async => List.unmodifiable(notes);

  @override
  Future<List<Note>> searchNotes(String query) async {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return List.unmodifiable(notes);
    return notes
        .where((n) => n.title.toLowerCase().contains(trimmed))
        .toList();
  }

  @override
  Future<Note?> getNoteById(int id) async {
    return notes.cast<Note?>().firstWhere(
          (n) => n?.id == id,
          orElse: () => null,
        );
  }

  @override
  Future<Note> addNote({required String title, String body = ''}) async {
    final note = Note(
      id: notes.length + 1,
      title: title,
      body: body,
      updatedAt: DateTime.now(),
      dirty: true,
    );
    notes.add(note);
    return note;
  }

  @override
  Future<void> deleteNote(int id) async {
    notes.removeWhere((n) => n.id == id);
  }

  @override
  Future<int> countDirty() async => notes.where((n) => n.dirty).length;

  @override
  Future<void> markAllSynced() async {}
}

Widget createTestWidget({required NoteRepository repository}) {
  return ProviderScope(
    overrides: [
      noteRepositoryProvider.overrideWithValue(repository),
    ],
    child: const MaterialApp(
      home: NotesPage(),
    ),
  );
}

void main() {
  testWidgets('Menampilkan daftar catatan dan memfilter berdasarkan search judul',
      (tester) async {
    final fakeRepo = FakeWidgetNoteRepository([
      Note(id: 1, title: 'Belanja Bulanan', body: 'Beras, Telur', updatedAt: DateTime.now()),
      Note(id: 2, title: 'Tugas Mobile Programming', body: 'Clean Architecture', updatedAt: DateTime.now()),
      Note(id: 3, title: 'Rencana Liburan', body: 'Pantai', updatedAt: DateTime.now()),
    ]);

    await tester.pumpWidget(createTestWidget(repository: fakeRepo));
    await tester.pumpAndSettle();

    // 1. Awalnya semua catatan tampil
    expect(find.text('Belanja Bulanan'), findsOneWidget);
    expect(find.text('Tugas Mobile Programming'), findsOneWidget);
    expect(find.text('Rencana Liburan'), findsOneWidget);

    // 2. Ketik 'Mobile' di search bar
    final searchField = find.byKey(const ValueKey('search_notes_field'));
    expect(searchField, findsOneWidget);
    await tester.enterText(searchField, 'Mobile');
    await tester.pumpAndSettle();

    // Catatan yang cocok muncul, yang lain tidak
    expect(find.text('Tugas Mobile Programming'), findsOneWidget);
    expect(find.text('Belanja Bulanan'), findsNothing);
    expect(find.text('Rencana Liburan'), findsNothing);

    // 3. Ketik kata kunci yang tidak ada -> empty state pencarian muncul
    await tester.enterText(searchField, 'KataKunciYangTidakAda');
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('empty_search_state')), findsOneWidget);
    expect(find.text('Tidak ada catatan dengan judul "KataKunciYangTidakAda"'), findsOneWidget);
    expect(find.byIcon(Icons.search_off_outlined), findsOneWidget);

    // 4. Tekan tombol clear search -> seluruh catatan kembali tampil
    final clearButton = find.byKey(const ValueKey('clear_search_button'));
    expect(clearButton, findsOneWidget);
    await tester.tap(clearButton);
    await tester.pumpAndSettle();

    expect(find.text('Belanja Bulanan'), findsOneWidget);
    expect(find.text('Tugas Mobile Programming'), findsOneWidget);
    expect(find.text('Rencana Liburan'), findsOneWidget);
  });

  testWidgets('Menampilkan empty state saat tidak ada catatan sama sekali',
      (tester) async {
    final emptyRepo = FakeWidgetNoteRepository([]);

    await tester.pumpWidget(createTestWidget(repository: emptyRepo));
    await tester.pumpAndSettle();

    // Menampilkan empty state dasar (belum ada catatan)
    expect(find.byKey(const ValueKey('empty_notes_state')), findsOneWidget);
    expect(find.text('Belum ada catatan. Tekan + untuk menambah.'), findsOneWidget);
    expect(find.byIcon(Icons.note_alt_outlined), findsOneWidget);
  });
}
