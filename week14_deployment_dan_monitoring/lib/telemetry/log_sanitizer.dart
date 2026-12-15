/// Menyamarkan data sensitif sebelum log dikirim ke layanan monitoring,
/// ditampilkan di laporan, atau ditempel ke prompt AI.
///
/// Fungsi ini sengaja murni (tanpa I/O) agar mudah diuji. Prinsipnya
/// "menghapus lebih baik daripada membocorkan": jika pola menyerupai token,
/// email, ID, atau query URL privat, ganti dengan penanda.
String sanitizeLog(String input) {
  var output = input;

  // Email.
  output = output.replaceAll(
    RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
    '[EMAIL_REDACTED]',
  );

  // Authorization: Bearer <token>.
  output = output.replaceAll(
    RegExp(r'bearer\s+[A-Za-z0-9._~+/=-]+', caseSensitive: false),
    'Bearer [TOKEN_REDACTED]',
  );

  // Pasangan key=value / key: value yang namanya menandakan rahasia.
  output = output.replaceAllMapped(
    RegExp(
      r'(api[_-]?key|token|password|passwd|secret|authorization|access[_-]?token)'
      r'(\s*[:=]\s*)([^\s,;]+)',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)}${match.group(2)}[SECRET_REDACTED]',
  );

  // Google API key yang umumnya diawali AIza.
  output = output.replaceAll(
    RegExp(r'AIza[0-9A-Za-z_-]{10,}'),
    '[GOOGLE_API_KEY_REDACTED]',
  );

  // UUID (mis. user id).
  output = output.replaceAll(
    RegExp(
      r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
    ),
    '[UUID_REDACTED]',
  );

  // Deretan hex panjang (mis. hash token/session).
  output = output.replaceAll(
    RegExp(r'\b[0-9a-fA-F]{32,}\b'),
    '[HEX_SECRET_REDACTED]',
  );

  // Query string URL privat: simpan host/path, buang nilai query.
  output = output.replaceAllMapped(
    RegExp(r'(https?://[^\s?#]+)\?[^\s#]+'),
    (match) => '${match.group(1)}?[QUERY_REDACTED]',
  );

  return output;
}

/// Membatasi nama layar/parameter event ke karakter aman, sehingga tidak ada
/// email, spasi, atau data pribadi yang ikut terkirim sebagai parameter.
String sanitizeEventName(String value) {
  final normalized = value
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
  if (normalized.isEmpty) {
    return 'unknown';
  }
  return normalized.length > 40 ? normalized.substring(0, 40) : normalized;
}
