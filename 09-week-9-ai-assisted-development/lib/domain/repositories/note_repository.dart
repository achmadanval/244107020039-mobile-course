import '../entities/note.dart';

/// Kontrak repository untuk entitas Note di layer Domain.
///
/// Interface ini berada di domain; implementasi detailnya (seperti SQLite)
/// berada di layer data. Domain tidak memiliki dependensi terhadap SQLite atau Flutter.
abstract class NoteRepository {
  Future<List<Note>> fetchNotes();

  Future<List<Note>> searchNotes(String query);

  Future<Note?> getNoteById(int id);

  Future<Note> addNote({required String title, String body = ''});

  Future<void> deleteNote(int id);

  Future<int> countDirty();

  Future<void> markAllSynced();
}
