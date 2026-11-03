# 📋 DOKUMEN SARAN, MASUKAN & REKOMENDASI FITUR PRAKIRA
**Aplikasi:** PRAKIRA — Early Warning & AI Flood Prediction System  
**Dokumen:** Analisis, Masukan Fitur & Rekomendasi Pengembangan Lanjutan  
**Tanggal:** 3 November 2026  
**Status Dokumen:** Terbuka untuk Evaluasi & Persetujuan Implementasi  

---

## 📌 1. Ringkasan Eksekutif & Latar Belakang

Dokumen ini disusun sebagai panduan strategis dan teknis untuk menyempurnakan aplikasi **PRAKIRA** sebelum diuji coba lebih luas kepada masyarakat dan penguji lapangan (*field testers*). Fokus utama dokumen ini adalah:
1. **Menghilangkan ambiguitas informasi lokasi pengguna** (membedakan status lokasi GPS riil vs wilayah yang sedang dipantau).
2. **Memperluas visualisasi hidrologi ke seluruh jaringan sungai** tanpa mengorbankan performa perangkat mobile.
3. **Mengaktifkan saluran data validasi lapangan (*ground truth crowdsourcing*)** melalui laporan teks dan foto dari warga untuk melatih akurasi Engine AI.
4. **Menata konsistensi antarmuka pengguna (UI/UX)**, termasuk standardisasi ikon navigasi chevron, penyatuan kartu *quick access*, dan penonaktifan simulasi cuaca manual yang membingungkan.

---

## 📍 2. Ekosistem Lokasi: Menghilangkan Ambiguitas (GPS vs Rumah vs Memantau)

### A. Masalah Teridentifikasi
Saat pertama kali masuk ke aplikasi, antarmuka langsung menampilkan **"Jakarta Pusat"** secara default sebelum GPS selesai membaca koordinat atau sebelum pengguna memilih wilayah. Hal ini menimbulkan kebingungan bagi pengguna yang tinggal di Tangerang Selatan atau Bekasi: *"Apakah aplikasi ini sedang mengukur risiko rumah saya saat ini, atau sedang mengukur Jakarta Pusat?"*

### B. Rekomendasi Solusi & Desain Fitur
1. **Persistensi "Lokasi Rumah Saya" (Default Utama):**
   - Setelah pengguna pertama kali login atau menetapkan titik rumahnya (contoh: *Pondok Kacang Prima, Tangsel*), aplikasi wajib mengunci (*hard-bind*) dasbor ke lokasi rumah tersebut.
   - Saat aplikasi dibuka kembali di lain waktu, dasbor **selalu membuka lokasi rumah pengguna**, tidak pernah lagi melompat ke Jakarta Pusat secara acak.
2. **Pembedaan Jelas 2 Mode Pantauan di Header:**
   - **Mode 1 — Rumah / GPS Terkini (Lokal):**
     - Label: `🏠 Rumah Saya: Pondok Kacang Prima` atau `📍 Lokasi Anda (GPS Aktif)`.
     - Ditandai dengan indikator titik hijau (*pulse dot*) yang menandakan data hidrologi mencerminkan perimeter hunian pengguna.
   - **Mode 2 — Menjelajah / Memantau Wilayah Lain:**
     - Jika pengguna sengaja memilih wilayah lain dari menu (misal: ingin mengecek rumah orang tua di Jakarta Timur atau rute jalan ke Jakarta Pusat):
     - Label: `👁️ Memantau Wilayah: Jakarta Timur`.
     - Disediakan tombol jalan pintas (*shortcut pill*): `[ ⟲ Kembali ke Rumah Saya ]` agar pengguna dengan satu ketukan dapat segera kembali ke kondisi wilayah tempat tinggalnya.
3. **Proteksi Form Input Alamat Baru:**
   - Memasang konfigurasi `enableDrag: false` dan `isDismissible: false` pada modal bottom sheet pengusulan wilayah/alamat baru.
   - Hal ini mencegah formulir tertutup sendiri (*auto-dismiss*) saat keyboard Android muncul (*window soft-input resize*).

---

## 🌊 3. Peta Hidrologi: Menampilkan Seluruh Jaringan Sungai & Engine AI

### A. Mengapa Saat Ini Baru 12 Koridor Sungai?
1. **Hierarki BBWS Ciliwung Cisadane & Dinas SDA:**
   Secara resmi, wilayah Jabodetabek terbagi ke dalam **13 Wilayah Sungai Strategis**. Ke-12 sungai yang telah kita masukkan (*Ciliwung, Cisadane, Pesanggrahan, Angke, Sunter, Bekasi, Cakung, Mookervaart, Serua, Krukut, Buaran, Grogol*) merupakan saluran pembuangan utama yang menampung **>95% debit limpasan banjir Jabodetabek**.
2. **Beban Rendering Vektor Mobile (Anti-Lag & Anti-Panas):**
   Jika seluruh ribuan anak kali, saluran penghubung (PHB), dan got permukiman digambar sekaligus ke dalam peta mobile, terdapat lebih dari $50.000$ titik koordinat yang harus dirender secara berulang pada 60 FPS, memicu penurunan performa (*lag*) dan boros baterai pada smartphone kelas menengah ke bawah.

### B. Dari Mana Asal Flagging Engine AI PRAKIRA?
* **Sungai Berpos Telemetri Fisik (8 Aliran):**
  Status siaga dipadukan antara sensor Tinggi Muka Air (TMA) resmi milik BBWSCC/Dinas SDA dengan tren debit air hulu.
* **Sungai Tanpa Pos Telemetri / Blind Spot (4 Aliran, cth: Kali Serua PKP Tangsel):**
  Status siaga dihitung **100% oleh Engine AI PRAKIRA** menggunakan model hidrometeorologi limpasan permukaan:
  $$Q = C \times I \times A$$
  - $I$ = Intensitas curah hujan radar satelit/BMKG di DAS hulu.
  - $C$ = Koefisien infiltrasi tutupan lahan (semen/aspal vs resapan).
  - $A$ = Luas tangkapan air hulu (*catchment area*).
  Hasil debit disimulasikan terhadap kapasitas tampung palung sungai: $>70\%$ kapasitas memicu **Waspada (Siaga 3)**, $>85\%$ **Siaga 2**, dan $>100\%$ memicu **Bahaya / Meluap (Siaga 1)**.

### C. Rekomendasi Solusi untuk Menampilkan SELURUH Aliran Sungai:
* **Menerapkan Sistem *Level of Detail (LoD)* Geografis:**
  - **Zoom Jauh (Level 9–11 / Skala Jabodetabek):** Menampilkan 13 Sungai Arteri Utama dengan garis bercahaya (*glow lines*).
  - **Zoom Sedang (Level 12–14 / Skala Kecamatan/Kota):** Menampilkan anak-anak kali sekunder (Kali Serua, Kali Cantiga, Kali Baru, dll).
  - **Zoom Dekat (Level >14 / Skala Kelurahan & RT/RW):** Menampilkan saluran mikro drainase permukiman dan saluran penghubung (PHB) dari GeoJSON resmi Dinas SDA / OpenStreetMap.
  Dengan arsitektur ini, seluruh aliran sungai dapat ditampilkan secara lengkap tanpa membuat aplikasi lambat.

---

## 📸 4. Crowdsourcing Laporan Warga: Teks & Upload Foto (Ground Truth)

### A. Konfirmasi Dokumentasi Sebelumnya
Sistem dokumentasi PRAKIRA telah merancang integrasi crowdsourcing warga pada:
* [`docs/ENGINEERING_BACKLOG.md`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/docs/ENGINEERING_BACKLOG.md) (T-1302: Form Laporan Warga & T-1303: Upload Foto Laporan).
* [`docs/PRD.md`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/docs/PRD.md) (Fase 2: Komunitas & Ground Truth Data).
* [`docs/INFRASTRUCTURE.md`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/docs/INFRASTRUCTURE.md) & [`docs/implementation/T-306.md`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/docs/implementation/T-306.md) (Entitas `FloodEvent` dan verifikasi resmi).

### B. Rekomendasi Mekanisme End-to-End
1. **Form Laporan Cepat 30 Detik di Aplikasi:**
   - **Pilihan Ketinggian:** Semata kaki (10–20 cm), Sebetis (30–40 cm), Selutut (50–60 cm), Sepaha/Dada (>100 cm).
   - **Kondisi Aliran:** Air mengalir tenang, air berarus deras, atau air tersumbat sampah.
   - **Deskripsi Teks:** Kolom catatan kondisi tanggul atau jalanan yang terputus.
2. **Modul Pengambilan & Upload Foto Berpenanda Geografis (Geotagged):**
   - Aplikasi mengambil foto langsung dari kamera smartphone.
   - Kompresi cerdas di perangkat (mengecilkan ukuran foto dari ~5 MB menjadi <300 KB tanpa menghilangkan detail tiang ukur atau batas air).
   - Menyematkan metadata koordinat GPS presisi, *timestamp*, dan akurasi sensor.
3. **Pemanfaatan Data oleh Engine AI PRAKIRA:**
   - Foto dan data kedalaman ini menjadi data pembanding nyata (*Ground Truth*) untuk mengoreksi bias model hidrologi AI secara berkala.

---

## 🚨 5. Sistem Alarm Sirine & Mitigasi Darurat

### Rekomendasi Fitur:
1. **Sirine Keras Bertingkat (Looping Audio):**
   - Suara sirine wailing keras 100% volume (*Emergency Alert System*) yang telah terpasang di `MainActivity.kt` dipertahankan sebagai garda darurat malam hari.
   - Notifikasi darurat harus terus bergetar dan membunyikan sirine hingga pengguna menekan tombol *"Matikan Alarm (Aman)"*.
2. **Penyelarasan Desain Tombol & Chevron:**
   - Tombol *"Curah hujan dan debit air terpantau normal"* diubah menjadi **`Icons.chevron_right_rounded`** berwarna **hitam/abu gelap (`#0F172A`)**.
   - Tombol *"Panduan evakuasi"* diubah chevronnya dari hijau menjadi **hitam/abu gelap (`#0F172A`)**.
   - Kedua tombol aksi utama ini menjadi seragam dan elegan.

---

## 🌤️ 6. Quick Access Multi-Hazard & Penataan Banner Cuaca

### Rekomendasi Fitur:
1. **Penyatuan 3 Quick Access ke Dalam Kontainer Soft:**
   - Mengelompokkan tombol Udara (AQI), Gempa Bumi, dan Badai/Petir ke dalam satu kontainer berlatar soft (`#FFFFFF` dengan outline halus `#E2E8F0` atau slate `#F8FAFC`).
   - Memberikan judul bagian yang elegan: **"PEMANTAUAN LAINNYA"** dengan sub-judul kecil *"Multi-Hazard Early Warning"*.
   - Mengubah seluruh label badge menjadi **"Akan Rilis"** untuk memberikan transparansi roadmap kepada pengguna.
2. **Penghapusan Tap Simulasi Manual di Banner Cuaca:**
   - Menghapus pemanggilan `_cycleRainMode` pada kartu cuaca dan banner.
   - Tampilan cuaca dan ilustrasi banner berjalan 100% otomatis (*Auto-Mode*) berdasarkan pembacaan data riil, menghilangkan kebingungan pengguna akibat ketidaksengajaan mengetuk layar.

---

## 🏘️ 7. Bank Data Banjir Mikro (Tingkat RT/RW)

### Rekomendasi Fitur:
1. **Integrasi Dataset Historis Open Data Jakarta & PetaBencana:**
   - Memetakan titik rawan banjir historis hingga kode RW.
2. **Analisis Cekungan Topografi (DEMNAS 8-Meter BIG):**
   - Menggunakan data ketinggian tanah digital untuk memetakan "kantong air" atau cekungan jalan perumahan yang rawan banjir saat curah hujan lokal melebihi kapasitas pompa pemukiman.

---

## 📊 8. Matriks Prioritas Eksekusi

| No | Komponen / Fitur | Tingkat Urgensi | Estimasi Pengerjaan | Target Hasil |
|---|---|:---:|:---:|---|
| 1 | Penyelarasan Chevron Hitam & Penghapusan Tap Simulasi Cuaca | **P0 (Sangat Mendesak)** | Cepat (< 15 menit) | Menghilangkan kebingungan visual pengguna |
| 2 | Penataan Kontainer Soft 3 Quick Access & Badge "Akan Rilis" | **P0 (Sangat Mendesak)** | Cepat (< 20 menit) | UI lebih teratur, bersih, dan menonjol |
| 3 | Proteksi Form Input Alamat (Anti-Close Otomatis) | **P0 (Sangat Mendesak)** | Cepat (< 15 menit) | Form stabil saat keyboard Android muncul |
| 4 | Penghapusan Ambiguitas Lokasi (Lock Lokasi Rumah vs GPS) | **P1 (Penting)** | Menengah (~ 30 menit) | Header membedakan Mode Rumah vs Mode Jelajah |
| 5 | Layering Multi-Tier Jaringan Sungai Peta (GeoJSON LoD) | **P2 (Pengembangan)** | Menengah | Seluruh sungai muncul bertahap sesuai zoom |
| 6 | Modul Upload Foto & Laporan Banjir Komunitas (Ground Truth) | **P2 (Pengembangan)** | Lanjutan | Warga dapat berkontribusi data lapangan |

---

*Dokumen ini dapat diperbarui dan dikembangkan seiring dengan jalannya uji coba aplikasi bersama pengguna.*

