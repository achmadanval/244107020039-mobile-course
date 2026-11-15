import '../entities/note.dart';
import '../repositories/note_repository.dart';

/// Use case bisnis untuk mengambil seluruh daftar catatan.
class GetNotes {
  const GetNotes(this._repository);

  final NoteRepository _repository;

  Future<List<Note>> call() {
    return _repository.fetchNotes();
  }
}
