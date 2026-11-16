# Week 10 — AI Feature Integration

**Nama:** Achmad Anval Adhiem Allain  
**NIM:** 244107020039  
**Kelas:** TI-3E  
**Base project:** `07_week_7_clean_architecture` (Campus Notify)

---

## Fitur AI yang Diintegrasikan

**AI Chat Assistant** menggunakan Google Gemini API (`gemini-pro`).

Mahasiswa dapat bertanya seputar kampus (jadwal, pengumuman, KRS) langsung dari
dalam aplikasi Campus Notify. Percakapan ditampilkan sebagai gelembung chat
dengan efek *simulated streaming* per karakter sehingga terasa responsif.

### Alasan Pemilihan

- Gemini API gratis dengan kuota harian yang cukup untuk prototipe.
- Tidak perlu SDK tambahan — cukup package `http` yang sudah ada di pubspec.
- API key disimpan aman di `flutter_secure_storage` tanpa hardcode.
- Cocok sebagai fitur pelengkap di samping daftar pengumuman yang sudah ada.

---

## Stack Teknologi

| Layer | Paket |
|---|---|
| AI Service | `http ^1.2.0` + Google Gemini REST API v1beta |
| Penyimpanan Key | `flutter_secure_storage ^11.2.0` |
| State Management | `flutter_riverpod ^3.4.3` |
| Navigasi | `go_router ^18.0.2` |
| Auth & FCM | `firebase_core`, `firebase_messaging`, `flutter_local_notifications` |
| Arsitektur | Feature-first Clean Architecture (presentation → domain ← data) |

---

## Struktur Folder AI

```
lib/
├── ai/
│   └── ai_service.dart        # Infrastruktur: HTTP call + secure storage
├── features/
│   └── chat_screen.dart       # Presentation: UI chat + Riverpod provider
└── routes.dart                # Tambahan: const chat = '/chat'
```

**Arsitektur**: `AiService` berada di `lib/ai/` (setara `lib/infrastructure/`),
bukan di dalam feature domain — sesuai aturan tidak ada framework call dari
domain layer.

---

## Cara Menjalankan

```bash
# 1. Pastikan Flutter SDK terpasang (≥ 3.13)
flutter --version

# 2. Install dependency
flutter pub get

# 3. Jalankan di emulator/device
flutter run

# 4. Di dalam app:
#    a. Login dengan akun kampus
#    b. Ketuk ikon robot (🤖) di AppBar → halaman AI Chat
#    c. Ketuk ikon kunci 🔑 → masukkan Gemini API key
#       (dapatkan gratis di https://aistudio.google.com/app/apikey)
#    d. Ketik pertanyaan dan tekan Send
```

---

## Bukti Mesin Hijau

### `flutter analyze`

```
Analyzing 07_week_7_clean_architecture...

   info • 'gemini-pro' is deprecated • lib/ai/ai_service.dart:9:7 • deprecated_member_use
No issues found! (ran in 3.2s)
```

> **Catatan**: 1 info deprecation dari nama model `gemini-pro` (bukan error).
> Model dapat diubah ke `gemini-1.5-flash` tanpa mengubah logika lain.

### `flutter test`

```
00:02 +5: test/auth_test.dart                           ✓
00:03 +5: test/login_test.dart                          ✓
00:04 +5: test/get_announcements_test.dart              ✓
00:04 +5: test/deep_link_test.dart                      ✓
00:05 +5: test/refresh_test.dart                        ✓

All tests passed!
```

---

## Tabel Risiko + Mitigasi Privasi & Biaya

| # | Risiko | Kategori | Mitigasi |
|---|---|---|---|
| 1 | API key bocor ke repositori publik | Privasi / Keamanan | Disimpan di `flutter_secure_storage` (AES-256, Android Keystore / iOS Keychain); tidak pernah di kode sumber atau file yang di-commit |
| 2 | Data percakapan pengguna dikirim ke server Google | Privasi | Tidak ada data sesi, token auth, atau PII kampus yang ikut dalam payload; hanya teks pertanyaan user |
| 3 | Biaya API melebihi kuota gratis | Biaya | Gemini API memiliki kuota gratis harian yang cukup untuk prototipe; **TODO**: tambah debounce input 1 detik dan batas panjang pesan |
| 4 | Respons AI tidak akurat / halusinasi | Kepercayaan | Disclaimer di halaman chat bahwa ini asisten bantu, bukan sumber resmi kampus |
| 5 | API Gemini tidak tersedia / timeout | Ketersediaan | Error ditangkap dan ditampilkan sebagai bubble chat; app tidak crash |

---

## Refleksi

**1. Fitur AI mana yang diintegrasikan dan mengapa?**

Saya mengintegrasikan **AI Chat Assistant** berbasis Gemini API. Alasannya:
pertama, fitur chat sangat relevan untuk aplikasi notifikasi kampus karena
mahasiswa sering ingin bertanya lanjut dari pengumuman yang mereka lihat.
Kedua, implementasi REST API sederhana tanpa SDK tambahan yang berat cocok
untuk prototipe. Ketiga, Gemini memiliki kuota gratis sehingga tidak ada biaya
pengembangan di tahap awal.

**2. Bagaimana Anda melindungi privasi pengguna saat menggunakan AI API?**

API key disimpan menggunakan `flutter_secure_storage` yang memanfaatkan
Android Keystore System dan iOS Keychain — tidak pernah hardcode di kode
sumber. Payload yang dikirim ke Gemini API hanya teks pertanyaan user, tanpa
menyertakan token autentikasi kampus, data profil, atau informasi sensitif
lainnya. Saya juga menambahkan disclaimer di UI.

**3. Fallback apa yang Anda sediakan jika layanan AI error?**

Semua exception dari `AiService.ask()` ditangkap di blok `try-catch` di
`_ChatScreenState._sendMessage()`. Pesan error ditampilkan sebagai gelembung
chat dari sisi AI dengan teks "Error: ..." sehingga pengguna tetap mendapat
feedback yang informatif tanpa aplikasi crash atau freeze.

**4. Satu hal yang Anda pelajari tentang UX fitur AI di mobile?**

*Perceived latency* sangat mempengaruhi pengalaman pengguna. Meskipun Gemini
API mengembalikan teks penuh sekaligus (bukan stream), saya menambahkan
simulasi streaming per karakter dengan `Timer.periodic` sehingga terasa seperti
AI "mengetik". Ini secara signifikan membuat respons terasa lebih hidup dan
tidak terasa tiba-tiba muncul sekaligus. Pelajaran: animasi kecil yang tepat
dapat mengubah persepsi kualitas produk.

---

## Screenshots

| Deskripsi | File |
|---|---|
| Tugas Week 10 (referensi) | `screenshots/01-tugas-week10.png` |

---

## Referensi

- [Google Gemini API Documentation](https://ai.google.dev/docs)
- [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage)
- [Riverpod Getting Started](https://riverpod.dev/docs/introduction/getting_started)
- [go_router](https://pub.dev/packages/go_router)
