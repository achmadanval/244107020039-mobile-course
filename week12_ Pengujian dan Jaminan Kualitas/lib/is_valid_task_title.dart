/// Judul tugas dianggap valid jika setelah dipangkas masih berisi teks.
bool isValidTaskTitle(String value) {
  return value.trim().isNotEmpty;
}
