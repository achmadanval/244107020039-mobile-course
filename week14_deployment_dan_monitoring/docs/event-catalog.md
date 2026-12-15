# Katalog Event Analytics

Hanya event yang **non-sensitif** yang diizinkan. Setiap event baru harus
ditinjau agar tidak membawa data pribadi.

## `beta_feedback_sent`

| Atribut | Nilai |
|---|---|
| Nama event | `beta_feedback_sent` |
| Dipicu oleh | Tekan tombol **Kirim event beta_feedback_sent** di layar Telemetry & beta |
| Tujuan | Menandai bahwa pengembang/tester melakukan aksi evaluasi pada build beta |
| Kepentingan evaluasi | Mengukur apakah alur evaluasi beta benar-benar dipakai |

### Parameter

| Parameter | Tipe | Contoh | Arti | Batasan |
|---|---|---|---|---|
| `screen_name` | string | `home` | Nama layar asal aksi | Dinormalisasi ke `a-z0-9_`, maksimal 40 karakter |

`screen_name` **bukan** data pribadi. Nilai seperti `anval@example.com` akan
menjadi `anval_example_com` (diuji di `test/telemetry_service_test.dart`).

### Yang tidak dikirim

- isi formulir atau judul tugas;
- email, nama, nomor telepon;
- password, token, API key, header Authorization;
- ID pengguna, UUID, advertising ID;
- URL privat dan query string;
- lokasi presisi atau isi file/gambar.

### Contoh log mode lokal (tidak dikirim ke server)

```text
[telemetry] event=beta_feedback_sent screen_name=home mode=localOnly
```

### Contoh pemanggilan

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {'screen_name': sanitizeEventName(screenName)},
);
```

## Error non-fatal uji

Bukan event Analytics, tetapi jalur Crashlytics yang dipakai untuk verifikasi:

```dart
await FirebaseCrashlytics.instance.recordError(
  error,
  StackTrace.current,
  reason: 'beta_nonfatal_test',
  fatal: false,
);
```

Pesan error sengaja statis dan tidak memuat data pengguna:
`Uji non-fatal dari layar beta. Tidak ada data pribadi.`

## Aturan penamaan event baru

1. Huruf kecil, `snake_case`, maksimal 40 karakter.
2. Tidak boleh memuat nilai dinamis (email, ID, judul) di nama event.
3. Parameter harus berupa kategori kecil dan terbatas, bukan teks bebas.
4. Tinjau ulang sebelum menambah parameter baru.
5. Dokumentasikan arti dan batasannya di file ini.