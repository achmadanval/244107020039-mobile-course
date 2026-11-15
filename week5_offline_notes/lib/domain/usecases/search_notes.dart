import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Fungsi filter daftar catatan berdasarkan judul (case-insensitive).
List<Note> filterNotes(List<Note> notes, String query) {
  final trimmed = query.trim().toLowerCase();
  if (trimmed.isEmpty) return notes;
  return notes
      .where((n) => n.title.toLowerCase().contains(trimmed))
      .toList();
}

/// Use case bisnis untuk mencari catatan berdasarkan judul.
class SearchNotes {
  const SearchNotes(this._repository);

  final NoteRepository _repository;

  Future<List<Note>> call(String query) {
    return _repository.searchNotes(query);
  }
}
