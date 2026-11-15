import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/note_repository_impl.dart';
import '../../domain/entities/note.dart';
import '../../domain/repositories/note_repository.dart';
import '../../domain/usecases/get_notes.dart';
import '../../domain/usecases/search_notes.dart';

/// Provider interface repository (DI composition root).
final noteRepositoryProvider = Provider<NoteRepository>((ref) {
  return NoteRepositoryImpl();
});

/// Use cases di domain.
final getNotesUseCaseProvider = Provider<GetNotes>((ref) {
  return GetNotes(ref.watch(noteRepositoryProvider));
});

final searchNotesUseCaseProvider = Provider<SearchNotes>((ref) {
  return SearchNotes(ref.watch(noteRepositoryProvider));
});

/// State pencarian judul catatan (query string).
final noteSearchQueryProvider =
    NotifierProvider<NoteSearchQueryNotifier, String>(
  NoteSearchQueryNotifier.new,
);

class NoteSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

/// State daftar catatan untuk UI yang reaktif terhadap query pencarian.
final notesProvider =
    AsyncNotifierProvider<NotesNotifier, List<Note>>(NotesNotifier.new);

class NotesNotifier extends AsyncNotifier<List<Note>> {
  @override
  Future<List<Note>> build() {
    final query = ref.watch(noteSearchQueryProvider);
    if (query.trim().isEmpty) {
      return ref.watch(getNotesUseCaseProvider).call();
    }
    return ref.watch(searchNotesUseCaseProvider).call(query);
  }

  Future<void> add({required String title, String body = ''}) async {
    await ref.read(noteRepositoryProvider).addNote(title: title, body: body);
    ref.invalidateSelf();
    ref.invalidate(dirtyCountProvider);
  }

  Future<void> remove(int id) async {
    await ref.read(noteRepositoryProvider).deleteNote(id);
    ref.invalidateSelf();
    ref.invalidate(dirtyCountProvider);
  }
}

/// Provider jumlah catatan yang belum disinkronkan.
final dirtyCountProvider = FutureProvider<int>((ref) {
  return ref.watch(noteRepositoryProvider).countDirty();
});

/// Provider detail catatan berdasarkan ID.
final noteByIdProvider = FutureProvider.family<Note?, int>((ref, id) {
  return ref.watch(noteRepositoryProvider).getNoteById(id);
});
