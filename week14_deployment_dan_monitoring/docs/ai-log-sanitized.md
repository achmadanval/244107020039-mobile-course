# Penggunaan AI, Log yang Disamarkan, dan Verifikasi

## 1. Konteks

AI dipakai untuk membantu:

- merancang abstraksi `TelemetryService` yang bisa diuji tanpa Firebase;
- merancang `sanitizeLog()` dan daftar pola rahasia;
- menyusun struktur laporan/ceklis rilis.

**Aturan yang dipegang:** sebelum log dikirim ke AI, hapus token, email, ID
pengguna, URL privat, dan payload sensitif. Konteks di bawah memakai data
**DUMMY** dan sudah disamarkan.

## 2. Log mentah (dummy, jangan dikirim apa adanya)

```text
2026-12-15T08:00:00Z ERROR Gagal sync untuk user anval@example.com
Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.dummy.payload
userId=123e4567-e89b-12d3-a456-426614174000
GET https://api.example.com/v1/tasks?token=abc123&email=anval@example.com
api_key=AIzaSyDUMMY1234567890abcdef
session=0123456789abcdef0123456789abcdef
```

## 3. Log setelah disamarkan (aman untuk laporan/AI)

Dihasilkan oleh `dart run tool/sanitize_demo.dart`:

```text
2026-12-15T08:00:00Z ERROR Gagal sync untuk user [EMAIL_REDACTED]
Authorization: [SECRET_REDACTED] [TOKEN_REDACTED]
userId=[UUID_REDACTED]
GET https://api.example.com/v1/tasks?[QUERY_REDACTED]
api_key=[SECRET_REDACTED]
session=[HEX_SECRET_REDACTED]
```

Bukti render: `screenshots/09-log-sanitizer.png`.

## 4. Prompt yang dipakai (ringkas, tanpa secret)

> "Saya punya aplikasi Flutter. Bantu rancang kelas telemetry yang membungkus
> Crashlytics dan Analytics, bisa diuji tanpa Firebase, punya fallback saat
> Firebase belum dikonfigurasi, dan hanya mengirim event `beta_feedback_sent`
> dengan parameter `screen_name`. Jangan memakai data pribadi. Beri kode dan
> alasan desainnya."

Tidak ada token/email/ID asli di prompt.

## 5. Saran AI dan verifikasinya

| # | Saran AI | Verifikasi | Hasil |
|---|---|---|---|
| 1 | Gunakan regex dengan flag inline `(?i)` untuk pencocokan tanpa peduli huruf besar/kecil | `flutter analyze --fatal-infos` | **Ditolak analyzer** (`valid_regexps`). Diganti `RegExp(..., caseSensitive: false)` |
| 2 | Bungkus `Firebase.initializeApp()` dengan try/catch dan fallback mode lokal | `flutter test` (5 test `TelemetryService`) + UI screenshot | **Diterima**, lulus |
| 3 | Normalisasi `screen_name` agar tidak membawa email/ID | Test dengan input `anval@example.com` | **Diterima**, hasil `anval_example_com` |
| 4 | Kirim error non-fatal buatan untuk verifikasi Crashlytics | Test `recordTestNonFatalError` | **Diterima di level kode**; belum di dashboard karena Firebase tidak aktif |
| 5 | Klaim bahwa dashboard sudah terverifikasi | Tidak ada akses Firebase | **Ditolak** — tidak diklaim, hanya batasan yang didokumentasikan |

### 5.1 Catatan uji perangkat

Saat aplikasi diuji di perangkat/emulator Android, ditemukan
bug **P0** yang tidak terlihat di test awal: tombol Telemetry memakai context di
atas `MaterialApp`, sehingga tidak membuka halaman. Perbaikan (`Builder`)
diverifikasi dengan regression test dan uji ulang di perangkat/emulator. Pelajaran: klaim
"fitur berfungsi" baru sah setelah reproduksi di perangkat/lingkungan nyata,
bukan hanya dari analisis kode atau saran AI.

## 6. Cara memverifikasi saran AI (ceklis)

1. Jalankan `dart format --output=none --set-exit-if-changed .`.
2. Jalankan `flutter analyze --fatal-infos`.
3. Jalankan `flutter test`.
4. Baca kode yang diusulkan; pastikan tidak ada secret hardcoded.
5. Reproduksi perilaku di test atau aplikasi sebelum mempercayai klaim.
6. Untuk klaim eksternal (dashboard, distribusi), minta bukti nyata; jika tidak
   ada, jangan dianggap benar.

## 7. Kesimpulan

AI mempercepat desain dan dokumentasi, tetapi **tidak** dijadikan sumber
kebenaran. Satu saran (flag regex) terbukti salah lewat analyzer dan diperbaiki.
Klaim yang tidak dapat diverifikasi (dashboard) tidak dibuat.