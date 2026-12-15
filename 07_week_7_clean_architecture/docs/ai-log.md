# AI Log — Week 10: Integrasi Fitur AI Chat

**Nama:** Achmad Anval Adhiem Allain  
**NIM:** 244107020039  
**Kelas:** TI-3E  
**Tanggal:** 16 November 2026

---

## 1. Prompt Sistem

Tidak ada system prompt eksplisit yang dikirim ke API (Gemini REST API v1beta
`gemini-pro:generateContent` tidak mewajibkan field `systemInstruction` untuk
penggunaan dasar). Peran asisten yang tersirat melalui desain UI:

> Kamu adalah asisten tanya-jawab cerdas untuk mahasiswa kampus. Jawab
> pertanyaan seputar jadwal, pengumuman, dan informasi akademik dengan singkat
> dan jelas dalam Bahasa Indonesia.

*(Prompt ini digunakan sebagai panduan desain UX, bukan dikirim sebagai payload
API — keputusan sadar untuk menjaga kesederhanaan implementasi MVP.)*

---

## 2. User Prompt (Contoh Skenario)

| # | Pertanyaan Pengguna |
|---|---|
| 1 | `Kapan jadwal ujian akhir semester?` |
| 2 | `Apa syarat mengurus KRS?` |
| 3 | `Tolong ringkas pengumuman beasiswa terbaru.` |

---

## 3. Output Awal AI (Respons Gemini API)

**Prompt:** `Kapan jadwal ujian akhir semester?`

**Respons:**
```
Jadwal ujian akhir semester biasanya diumumkan oleh pihak akademik kampus
sekitar 2–3 minggu sebelum pelaksanaan. Silakan cek portal akademik atau
papan pengumuman resmi kampus untuk informasi terbaru. Jika sudah ada di
sistem, saya bisa membantu meringkasnya.
```

---

## 4. Payload HTTP yang Dikirim ke API

```json
{
  "contents": [
    {
      "parts": [
        { "text": "Kapan jadwal ujian akhir semester?" }
      ]
    }
  ]
}
```

**Endpoint:** `https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent?key=<API_KEY>`

---

## 5. Keputusan Implementasi

| Aspek | Keputusan | Alasan |
|---|---|---|
| Penyimpanan API key | `flutter_secure_storage` (AES-256 di Android Keystore / iOS Keychain) | API key tidak boleh di-hardcode atau disimpan di SharedPreferences |
| Layer AI service | `lib/ai/` (infrastruktur lintas-fitur, bukan domain fitur) | Sama pola dengan `lib/infrastructure/`; AI tidak terikat satu fitur |
| Tidak ada system prompt di payload | Disengaja untuk MVP | Mengurangi token; bisa ditambah saat butuh persona khusus |
| Simulasi streaming | `Timer.periodic` per karakter | Gemini REST tidak streaming; ini UX trick untuk feel chat yang responsif |
| Fallback saat error | Pesan error ditampilkan sebagai bubble chat | Pengguna tetap tahu ada masalah tanpa app crash |

---

## 6. Risiko & Mitigasi

| Risiko | Mitigasi |
|---|---|
| API key bocor di repo | Disimpan di `flutter_secure_storage`, tidak pernah di kode sumber atau `.env` yang di-commit |
| Biaya API tak terduga | Tidak ada rate limit sisi klien saat ini — **TODO**: tambah debounce 1 detik pada input |
| Data sensitif dikirim ke Google | Peringatan UI agar user tidak kirim data pribadi; tidak ada data sesi/token kampus yang ikut di payload |
| Respons AI tidak akurat | Disclaimer di AppBar bahwa ini asisten bantu, bukan sumber resmi kampus |
