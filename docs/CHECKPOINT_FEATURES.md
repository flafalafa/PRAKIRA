# 📋 DOKUMENTASI CHECKPOINT FITUR & ROADMAP PRAKIRA
**Aplikasi:** PRAKIRA — Early Warning & Flood Prediction System  
**Status Terkini:** v1.1.0 — **TAHAP 1 SELESAI DIEKSEKUSI (BUILD READY)**  
**Dokumen:** Checkpoint Fitur & Eksekusi Roadmap  
**Tanggal Update:** 30 Oktober 2026  

---

## 📌 Ringkasan Status Tahap 1 & Tahap 2

```mermaid
flowchart LR
    subgraph TAHAP_1["🚀 TAHAP 1 (SELESAI DIEKSEKUSI)"]
        F1["Fitur 1: Persistent Session (Tanpa Auto-Logout)"]
        F2["Fitur 2: Call BPBD Multi-Wilayah (8 Posko Jabodetabek)"]
        F3["Fitur 3: Penamaan Resmi Google Sign-In 'PRAKIRA'"]
        F4["Fitur 4: Alarm Sirine & Getar Kritis (Bypass DND)"]
    end
    
    subgraph TAHAP_2["⚡ TAHAP 2 (SELANJUTNYA)"]
        F5["Fitur 5: Presisi UI Header Mockup 'prakira home'"]
        F7["Fitur 7: Animasi Cuaca Dinamis (GPU Canvas Tanpa Lag)"]
        F6["Fitur 6: Sistem Langganan Berbayar & Monetisasi"]
    end

    TAHAP_1 --> TAHAP_2
```

---

## 🎯 Detail Eksekusi Tahap 1 (Selesai)

### ✅ Checkpoint 1: Persistent Session (Nonaktifkan Auto-Logout)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi:**
  - [`mobile/lib/core/storage/session_manager.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/storage/session_manager.dart): Sesi login dipertahankan selama profil pengguna tersimpan di Keystore hardware aman.
  - [`mobile/lib/core/network/interceptors/auth_interceptor.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/network/interceptors/auth_interceptor.dart): Peniadaan penghapusan sesi otomatis pada error jaringan atau masa refresh token habis. Pengguna tetap login secara offline.
  - [`mobile/lib/features/auth/presentation/controllers/auth_controller.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/auth/presentation/controllers/auth_controller.dart): Menonaktifkan auto-kick. Sesi hanya terhapus jika pengguna menekan tombol "Keluar" secara sadar di Profil.
  - [`backend/app/config/settings.py`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/backend/app/config/settings.py): Token akses diperpanjang menjadi 525.600 menit (1 tahun).

---

### ✅ Checkpoint 2: Fitur Call BPBD Multi-Wilayah di Halaman Profile
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Baru & Termodifikasi:**
  - [`mobile/lib/features/profile/presentation/widgets/bpbd_call_bottom_sheet.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/widgets/bpbd_call_bottom_sheet.dart): Bottom Sheet interaktif berisi direktori lengkap 8 BPBD Jabodetabek dengan pencarian cepat:
    1. **BPBD Provinsi DKI Jakarta:** Call Center 112 / (021) 112, WA Posko: 0813-1888-2112
    2. **BPBD Kota Tangerang Selatan:** Call Center 112 / (021) 75671515, WA: 0812-8923-2617
    3. **BPBD Kota Tangerang:** Call Center 112 / (021) 5582144, WA: 0811-1500-112
    4. **BPBD Kota Bogor:** Call Center 112 / (0251) 8321197, WA: 0888-0911-3733
    5. **BPBD Kab. Bogor:** Call Center 112 / (021) 87914800, WA: 0812-1010-9008
    6. **BPBD Kota Depok:** Call Center 112 / (021) 77823671, WA: 0811-1255-792
    7. **BPBD Kota Bekasi:** Call Center 112 / (021) 88950205, WA: 0812-1234-8895
    8. **BPBD Kab. Bekasi:** Call Center 112 / (021) 89970000, WA: 0811-1901-112
  - Aksi 1-tap: **Call 112**, **Hotline Posko**, dan **Chat WhatsApp Posko** dengan pesan template otomatis.
  - [`mobile/lib/features/profile/presentation/screens/profile_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/screens/profile_screen.dart): Mengintegrasikan kartu panggilan darurat menjadi tombol interaktif.

---

### ✅ Checkpoint 3: Penamaan Resmi 'PRAKIRA' di Google Sign-In
* **Status:** **TERVERIFIKASI & PANDUAN LENGKAP SIAP**
* **Analisis Akar Masalah:**
  - Terverifikasi pada [`google-services.json`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/google-services.json#L3) bahwa `219115849710` adalah nomor project Google Cloud (`project_number`).
  - Google secara default menamai aplikasi dengan format `project-<nomor>` sampai admin mengubahnya pada *OAuth Consent Screen*.
* **Langkah Konfigurasi di Google Cloud Console:**
  1. Buka [Google Cloud Console - OAuth Consent Screen](https://console.cloud.google.com/apis/credentials/consent).
  2. Pilih proyek `prakira-ae04c`.
  3. Klik **Edit App** > Masukkan **App name:** `PRAKIRA`.
  4. Upload logo aplikasi PRAKIRA.
  5. Masukkan email support dan developer, lalu klik **Save**.
  *Setelah disimpan, seluruh email verifikasi dan dialog Google akan bertuliskan resmi "PRAKIRA".*

---

### ✅ Checkpoint 4: Sistem Alarm Sirine & Getar Kritis (Peringatan Bahaya)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Baru & Termodifikasi:**
  - [`mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt):
    - Implementasi `MethodChannel("com.prakira.app/emergency_alarm")`.
    - Menggunakan `RingtoneManager.TYPE_ALARM` dengan `AudioAttributes.USAGE_ALARM` (suara alarm kencang menembus mode senyap/DND).
    - Pola getaran kuat darurat: `[0, 1000, 400, 1000, 400, 2000]` ms secara looping.
    - Notifikasi Heads-Up prioritas tertinggi (`NotificationManager.IMPORTANCE_HIGH`).
  - [`mobile/lib/core/services/emergency_alarm_service.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/services/emergency_alarm_service.dart): Jembatan Flutter untuk memicu dan mematikan alarm.
  - [`mobile/lib/features/profile/presentation/screens/profile_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/screens/profile_screen.dart): Menambahkan tombol **"Uji Coba Alarm & Getar Kritis"** di Profil, lengkap dengan dialog interaktif untuk mematikan alarm secara aman.

---

## ⚡ Rencana Eksekusi Tahap 2 (Selanjutnya)

1. **Checkpoint 5 (UI Header Mockup "prakira home"):**
   - Penyesuaian proporsi tinggi, radius kurva kartu lokasi, dan ambient blending tepi sungai agar identik dengan mockup desain referensi.
2. **Checkpoint 7 (Interaksi Cuaca Dinamis Panas / Hujan):**
   - Partikel rintik hujan menggunakan GPU Canvas Vektor (`CustomPainter`).
   - Fitur *Auto-Pause saat scroll* dan *Eco Battery Mode*.
3. **Checkpoint 6 (Sistem Subscribed Berbayar & Monetisasi):**
   - Integrasi arsitektur fitur Basic vs Pro.
   - Setup Google Play Billing & QRIS Payment Gateway.

---

*Dokumen ini merupakan checkpoint resmi status pengembangan PRAKIRA v1.1.0.*
