# 📋 DOKUMENTASI CHECKPOINT FITUR & ROADMAP PRAKIRA
**Aplikasi:** PRAKIRA — Early Warning & Flood Prediction System  
**Status Terkini:** v1.2.1 — **PENYELARASAN UI PRESISI 1:1 MASTER HOME DIVERIFIKASI (BUILD READY)**  
**Dokumen:** Checkpoint Fitur & Eksekusi Roadmap  
**Tanggal Update:** 30 Oktober 2026  

---

## 📌 Ringkasan Status Proyek

```mermaid
flowchart LR
    subgraph TAHAP_1["✅ TAHAP 1 (SELESAI & DIVERIFIKASI)"]
        F1["Fitur 1: Persistent Session (Tanpa Auto-Logout)"]
        F2["Fitur 2: Call BPBD Multi-Wilayah (8 Posko Jabodetabek)"]
        F3["Fitur 3: Penamaan Resmi Google Sign-In 'PRAKIRA'"]
        F4["Fitur 4: Alarm Sirine & Getar Kritis (Bypass DND)"]
    end
    
    subgraph TAHAP_2["✅ TAHAP 2 (SELESAI & PENYELARASAN 1:1 MASTER HOME)"]
        F5["Fitur 1: Rounded Bottom Corners Kanan-Kiri Banner (Radius 32)"]
        F7["Fitur 2: Kartu Tunggal Terpadu (Location Bar & Status Menyatu)"]
        F8["Fitur 3: Blok Status Hijau Solid (Emerald Green) & Tipografi Putih"]
        F9["Fitur 4: Simulasi Cuaca Hujan & Animasi GPU Canvas"]
    end

    subgraph TAHAP_3["⚡ TAHAP 3 (ROADMAP SELANJUTNYA)"]
        F6["Fitur 6: Sistem Langganan Berbayar & Monetisasi Basic vs Pro"]
    end

    TAHAP_1 --> TAHAP_2 --> TAHAP_3
```

---

## 🎨 Perbaikan UI Presisi Mengikuti Referensi "Master Home"

| Poin Perbaikan | Kondisi Sebelumnya (Capture) | Kondisi Baru (Presisi Master Home) |
| :--- | :--- | :--- |
| **1. Tanda Merah (Bawah Banner)** | Banner terpotong garis lurus kaku di tepi kiri & kanan layar. | **Sudut bawah banner membulat melengkung ke dalam (`Radius.circular(32)`)**, sehingga transisi ke latar belakang aplikasi tampak sangat halus dan estetik. |
| **2. Tanda Biru (Kartu Status)** | Lokasi dan Status Banjir terpisah menjadi 2 kartu mengambang yang terputus. | **Menyatu menjadi 1 Kontainer Kartu Putih Utama (`UnifiedHeroFloodCard`)**, di mana bilah lokasi berada di bagian atas dan langsung tersambung mulus dengan status risiko. |
| **3. Tanda Ungu (Warna Blok Status)** | Menggunakan warna hijau mint pastel pudar. | **Warna Hijau Solid Zamrud / Emerald (`#16A34A` ke `#15803D`)**, dengan seluruh teks ("Kondisi Aman", "Risiko Banjir Rendah", "Aman dalam 1 jam ke depan"), lencana perisai, dan ring donut gauge 15% berwarna putih solid bersih. |
| **4. Greeting Header** | Icon cuaca di depan `Selamat Siang, admin 👋`. | **Icon cuaca dihapus**, icon dadah `👋` dipindah ke samping ucapan waktu (`Selamat Sore 👋,`), nama pengguna di baris bawah (`Admin`) tanpa icon, dengan bayangan teks lembut. |
| **5. Banner HD Baru** | Banner resolusi rendah lama. | **4 Banner Baru Terintegrasi**: Pagi (Sunrise), Siang (Bright Sky), Sore (Sunset Dusk), Malam (Moon & Stars). |
| **6. Pemisahan Banner Gerimis vs Hujan Lebat** | Hujan hanya memakai 1 jenis placeholder banner. | **Banner Adaptif Cuaca**: Jika **Gerimis**, banner tetap memakai banner waktu cerah saat ini (`banner_pagi/siang/sore/malam`) + animasi rintik halus. Jika **Hujan Lebat / Badai**, beralih otomatis ke gambar badai khusus: `Prakira_hujan_pagisiang` (Pagi & Siang) dan `Prakira_hujan_soremalam` (Sore & Malam) + animasi hujan lebat berkecepatan tinggi & sapuan angin. |
| **7. Seleksi Wilayah Berbasis Provinsi/Kota** | Flat list tanpa pengelompokan wilayah. | **Hierarki Wilayah Terstruktur**: Dikelompokkan per provinsi/kota (**Banten** [Pilot Uji Coba], **DKI Jakarta** [11 Wilayah], **Jawa Barat** [Hulu Sungai]). Kawasan **Pondok Kacang Prima (Tangsel)** terintegrasi penuh ke model AI hidrodinamika (debit air, waktu transit, peluang banjir 1 jam). |
| **8. Deskripsi Resmi PRAKIRA di Profil** | Teks deskripsi umum singkat. | **Pembaruan Narasi Resmi**: Menjelaskan fokus uji coba kawasan Pondok Kacang Prima, kecerdasan buatan (AI) 1 jam ke depan, dan peningkatan kesiapsiagaan warga. |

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
* **Langkah Konfigurasi di Google Cloud Console:**
  1. Buka [Google Cloud Console - OAuth Consent Screen](https://console.cloud.google.com/apis/credentials/consent).
  2. Pilih proyek `prakira-ae04c`.
  3. Klik **Edit App** > Masukkan **App name:** `PRAKIRA`.
  4. Upload logo aplikasi PRAKIRA.
  5. Masukkan email support dan developer, lalu klik **Save**.

---

### ✅ Checkpoint 4: Sistem Alarm Sirine & Getar Kritis (Peringatan Bahaya)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Baru & Termodifikasi:**
  - [`MainActivity.kt`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt):
    - Implementasi `MethodChannel("com.prakira.app/emergency_alarm")`.
    - Menggunakan `RingtoneManager.TYPE_ALARM` dengan `AudioAttributes.USAGE_ALARM`.
    - Pola getaran kuat darurat: `[0, 1000, 400, 1000, 400, 2000]` ms secara looping.
    - Notifikasi Heads-Up prioritas tertinggi (`NotificationManager.IMPORTANCE_HIGH`).
  - [`emergency_alarm_service.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/services/emergency_alarm_service.dart): Jembatan Flutter untuk memicu dan mematikan alarm.
  - [`profile_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/screens/profile_screen.dart): Menambahkan tombol "Uji Coba Alarm & Getar Kritis" di Profil.

---

## ⚡ Tahap 3 (Roadmap Selanjutnya): Monetisasi & Subscribed Berbayar

1. **Model Fitur Basic (Gratis):**
   - Pantauan cuaca standar & grafik debit air terkini.
   - Peringatan dini level dasar.
2. **Model Fitur Eksklusif / Pro (Berbayar):**
   - Prediksi AI banjir 1 - 3 jam ke depan berbasis hidrodinamika.
   - Peringatan otomatis sirine alarm darurat tembus mode senyap saat bahaya.
   - Radar presipitasi awan resolusi tinggi & radius peringatan kustom per keluarga.
3. **Pilihan Integrasi Pembayaran:**
   - Google Play In-App Purchase (IAP) untuk langganan bulanan / tahunan.
   - QRIS / Midtrans / Xendit untuk pembayaran lokal sekali bayar / donasi keselamatan.
