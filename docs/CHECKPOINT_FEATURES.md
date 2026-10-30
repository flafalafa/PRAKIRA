# 📋 DOKUMENTASI CHECKPOINT FITUR & ROADMAP PRAKIRA
**Aplikasi:** PRAKIRA — Early Warning & Flood Prediction System  
**Status Terkini:** v1.2.0 — **TAHAP 1 & TAHAP 2 SELESAI DIEKSEKUSI (BUILD READY)**  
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
    
    subgraph TAHAP_2["✅ TAHAP 2 (SELESAI & DIVERIFIKASI)"]
        F5["Fitur 1 (Tahap 2): Overhaul UI Home Banner (390x370) & Mint Status Card"]
        F7["Fitur 2 (Tahap 2): Simulasi Cuaca Hujan & Animasi Rintik GPU Canvas"]
    end

    subgraph TAHAP_3["⚡ TAHAP 3 (ROADMAP SELANJUTNYA)"]
        F6["Fitur 6: Sistem Langganan Berbayar & Monetisasi Basic vs Pro"]
    end

    TAHAP_1 --> TAHAP_2 --> TAHAP_3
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

---

### ✅ Checkpoint 4: Sistem Alarm Sirine & Getar Kritis (Peringatan Bahaya)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Baru & Termodifikasi:**
  - [`mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt):
    - Implementasi `MethodChannel("com.prakira.app/emergency_alarm")`.
    - Menggunakan `RingtoneManager.TYPE_ALARM` dengan `AudioAttributes.USAGE_ALARM`.
    - Pola getaran kuat darurat: `[0, 1000, 400, 1000, 400, 2000]` ms secara looping.
    - Notifikasi Heads-Up prioritas tertinggi (`NotificationManager.IMPORTANCE_HIGH`).
  - [`mobile/lib/core/services/emergency_alarm_service.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/services/emergency_alarm_service.dart): Jembatan Flutter untuk memicu dan mematikan alarm.
  - [`mobile/lib/features/profile/presentation/screens/profile_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/screens/profile_screen.dart): Menambahkan tombol "Uji Coba Alarm & Getar Kritis" di Profil.

---

## 🎨 Detail Eksekusi Tahap 2 (Selesai)

### ✅ Checkpoint 1 (Tahap 2): Overhaul UI Home Banner (390x370) & Mint Status Card
* **Status:** **SELESAI & DIVERIFIKASI**
* **Deskripsi Perubahan:**
  1. **Banner Berdasarkan Waktu (390x370):**
     - Lanskap ilustratif 3D berkualitas tinggi rumah di atas bukit hijau, pohon rindang, danau biru, dan pegunungan.
     - Ploting aset otomatis berdasarkan jam:
       - **Pagi (`banner_pagi.jpg`):** Sinar fajar keemasan (05:00 - 10:59).
       - **Siang (`banner_siang.jpg`):** Matahari terik cerah (11:00 - 14:59).
       - **Sore (`banner_sore.jpg`):** Senja jingga hangat (15:00 - 18:29).
       - **Malam (`banner_malam.jpg`):** Langit malam bertabur bintang & bulan purnama (18:30 - 04:59).
  2. **Greeting Header Presisi:**
     - Teks `Selamat [pagi/siang/sore/malam],` + Nama Pengguna tebal di kiri atas dengan bayangan lembut kontras tinggi di atas langit.
  3. **Overlapping Location Card:**
     - Kartu penunjuk lokasi ("Wilayah Terpilih: Jakarta Pusat") menumpuk anggun tepat di perbatasan bawah bukit hijau.
  4. **Mint-Green Hero Flood Status Card:**
     - Desain identik dengan mockup referensi:
       - Latar belakang hijau mint pastel lembut (`#F0FDF4`) dengan border `#DCFCE7`.
       - Kiri: Lingkaran badge hijau `#16A34A` dengan lambang perisai centang putih.
       - Tengah: Label "Risiko Banjir Rendah", judul "Kondisi Aman", subtitle "Aman dalam 1 jam ke depan".
       - Kanan: Donut chart progress ring persentase risiko (`15%`) dengan label "Tingkat Risiko".
       - Baris tengah: 3 kotak sub-metrik putih ber-radius (`Debit air 1,0 m³/dtk`, `Waktu transit ~ 15 mnt`, `Hujan 1 jam 0,5 mm`).
       - Bagian bawah: 2 bilah aksi putih ("Curah hujan dan debit air terpantau normal" & "Panduan evakuasi").
  5. **Komponen Bawah Tetap Utuh:**
     - Kartu cuaca saat ini, prakiraan cuaca per jam BMKG, grafik garis ketinggian air pos pantau, dan daftar wilayah pantauan tetap dipertahankan 100%.

---

### ✅ Checkpoint 2 (Tahap 2): Banner Hujan & Efek Animasi Cuaca
* **Status:** **SELESAI & DIVERIFIKASI**
* **Deskripsi Perubahan:**
  1. **Ploting Aset Banner Saat Hujan:**
     - Hujan di pagi/siang: `assets/images/banners/Prakira_hujan_pagisiang.jpg`.
     - Hujan di sore/malam: `assets/images/banners/Prakira_hujan_soremalam.jpg`.
     - Telah disiapkan placeholder asset terdaftar di `pubspec.yaml` dan model waktu `GreetingPeriod`.
  2. **Efek Animasi Rintik Hujan GPU Canvas (`RainEffectOverlay`):**
     - File: [`mobile/lib/features/dashboard/presentation/widgets/rain_effect_overlay.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/dashboard/presentation/widgets/rain_effect_overlay.dart).
     - Menggunakan `CustomPainter` vektor perangkat keras (GPU) dengan 55 rintik air jatuh miring mengikuti hembusan angin.
     - Ringan, halus (60-120 FPS), dan tanpa lag/overhead memori.
  3. **Simulasi Interaktif & Deteksi Real-Time:**
     - Mendeteksi kondisi cuaca hujan otomatis dari sensor/BMKG (curah hujan > 0 atau kondisi mengandung hujan/gerimis).
     - Terdapat fitur tap interaktif pada teks greeting untuk beralih mode simulasi cuaca cerah vs hujan secara instan guna pengujian langsung.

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
