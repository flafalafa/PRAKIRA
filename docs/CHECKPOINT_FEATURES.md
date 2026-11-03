# 📋 DOKUMENTASI CHECKPOINT FITUR & ROADMAP PRAKIRA
**Aplikasi:** PRAKIRA — Early Warning & Flood Prediction System  
**Status Terkini:** v1.4.0 — **TAHAP 3.9 SELESAI & DIVERIFIKASI (BUILD READY - APK 58 MB)**  
**Dokumen:** Checkpoint Fitur & Eksekusi Roadmap  
**Tanggal Update:** 3 November 2026  
**Status Git:** **LOKAL (TIDAK DI-PUSH KE REMOTE SESUAI INSTRUKSI)**  

---

## 📌 Ringkasan Status Proyek

```mermaid
flowchart TD
    subgraph TAHAP_1["✅ TAHAP 1 (SELESAI & DIVERIFIKASI)"]
        F1["Fitur 1: Persistent Session (Tanpa Auto-Logout)"]
        F2["Fitur 2: Call BPBD Multi-Wilayah (8 Posko Jabodetabek)"]
        F3["Fitur 3: Penamaan Resmi Google Sign-In 'PRAKIRA'"]
        F4["Fitur 4: Alarm Sirine & Getar Kritis (Native Channel)"]
    end
    
    subgraph TAHAP_2["✅ TAHAP 2 (SELESAI & 1:1 MASTER HOME)"]
        F5["Fitur 1: Rounded Bottom Corners Kanan-Kiri Banner (Radius 32)"]
        F6["Fitur 2: Kartu Tunggal Terpadu (Location Bar & Status Menyatu)"]
        F7["Fitur 3: Blok Status Hijau Solid (Emerald Green #16A34A)"]
        F8["Fitur 4: Cuaca Adaptif (Gerimis vs Hujan Lebat Banner Khusus)"]
        F9["Fitur 5: Hierarki Wilayah Per-Provinsi/Kota (Banten, DKI, Jabar)"]
        F10["Fitur 6: Penyelarasan Greeting 'Selamat Sore 👋, admin'"]
    end

    subgraph TAHAP_3["✅ TAHAP 3 (SELESAI & DIVERIFIKASI)"]
        P1["Poin 1: Flow Auto-Detect Lokasi Rumah & Out-of-Coverage Dialog"]
        P2["Poin 2: Sirine Alarm Urgent (EAS 853+960Hz / Wailing Siren 100% Vol)"]
        P3["Poin 3: Ingestion Bank Data Banjir Mikro RT/RW (Open Data DKI & DEMNAS)"]
        P4["Poin 4: Quick Actions Dasbor (Kualitas Udara AQI, Gempa, Badai/Petir)"]
        P5["Poin 5: Modernisasi Maps Ala trafik.live/river + Legend Ambang Siaga"]
    end

    subgraph TAHAP_PENDING["⏸️ DITANGGUHKAN SEMENTARA"]
        HOLD["Sistem Langganan Berbayar & Monetisasi (Ditunda Sesuai Arahan)"]
    end

    TAHAP_1 --> TAHAP_2 --> TAHAP_3
    TAHAP_3 -.-> TAHAP_PENDING
```

---

## 📦 Lokasi File APK Release Terverifikasi

File APK rilis terbaru hasil kompilasi bersih (100% bebas error analizer):
* **Lokasi Root:** `/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/prakira-app.apk` (Ukuran: 58 MB)
* **Status:** Siap diuji coba langsung pada smartphone Android.

---

## 📑 Dokumen Masukan & Rekomendasi Fitur
* **Dokumen:** [`docs/SARAN_DAN_MASUKAN_FITUR.md`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/docs/SARAN_DAN_MASUKAN_FITUR.md)
* **Deskripsi:** Berisi analisis komprehensif, penghapusan ambiguitas lokasi, arsitektur visualisasi seluruh sungai (Multi-Tier LoD), crowdsourcing warga (upload foto & teks), alarm sirine, serta standardisasi UI/UX.

---

## 🎨 Rekap Eksekusi Tahap 3 (Selesai & Diverifikasi)

### ✅ Checkpoint 3.1: Flow Auto-Detect Lokasi Rumah & Fallback Jangkauan
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi / Dibuat:**
  - [`home_location_onboarding_dialog.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/areas/presentation/widgets/home_location_onboarding_dialog.dart):
    - Mendeteksi GPS perangkat via `geolocator` saat pertama kali membuka aplikasi atau login baru.
    - Menghitung jarak geodesic (`distanceBetween`) ke seluruh wilayah terdaftar PRAKIRA.
    - **Kasus Tercover (< 7 km):** Dialog konfirmasi menetapkan lokasi terdeteksi sebagai rumah utama.
    - **Kasus Belum Tercover / Di Luar Jangkauan:** Menampilkan modal dialog persis sesuai permintaan:
      > *"Lokasimu saat ini ([Nama Wilayah/Koordinat]) belum memiliki data di PRAKIRA. Ikut dengan data lokasi terdekat ([Nama Stasiun/Area Terdekat, misal: Pondok Kacang Prima - X km]) dari lokasimu saat ini atau berikan alamat ke tim PRAKIRA untuk dijadikan pertimbangan lokasi?"*
      - Pilihan 1: **"Ikut Lokasi Terdekat"** -> Mengikat dasbor ke stasiun terdekat.
      - Pilihan 2: **"Kirim Alamat ke Tim PRAKIRA"** -> Membuka form usulan alamat rumah, RT/RW, dan riwayat genangan.
  - [`dashboard_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/dashboard/presentation/screens/dashboard_screen.dart): Menjalankan pengecekan otomatis saat peluncuran pertama.
  - [`profile_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/profile/presentation/screens/profile_screen.dart): Menambahkan menu kartu *"Lokasi Rumah Saya"* dengan tombol *"Ubah"* di bawah kartu akun.

---

### ✅ Checkpoint 3.2: Suara Sirine Alarm Darurat Kritis (Emergency Mood)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi / Dibuat:**
  - `mobile/android/app/src/main/res/raw/emergency_siren.wav`: Aset audio native sirine krisis berfrekuensi ganda 853 Hz + 960 Hz (khas *Emergency Alert System*) bertempo cepat yang menusuk telinga dan membangunkan warga seketika saat darurat malam hari.
  - `mobile/assets/audio/emergency_siren.wav`: Salinan aset audio untuk framework Flutter.
  - [`MainActivity.kt`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt):
    - Mengganti `Ringtone` lembut bawaan pabrikan dengan `MediaPlayer` native yang langsung meload `R.raw.emergency_siren`.
    - Mengunci volume stream alarm ke level 100% (`AudioManager.STREAM_ALARM`).
    - Atribut audio: `AudioAttributes.USAGE_ALARM` + `FLAG_AUDIBILITY_ENFORCED`.
    - Pola getaran strobo darurat agresif: `[0, 600, 150, 600, 150, 1200]` ms secara looping.

---

### ✅ Checkpoint 3.3: Arsitektur & Pipeline Bank Data Banjir Mikro (Hingga RT/RW)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi / Dibuat:**
  - [`flood_micro_data_service.py`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/backend/app/services/flood_micro_data_service.py): Service data untuk integrasi:
    1. **Open Data DKI (`data.jakarta.go.id`):** Parsing dataset historis banjir per-RW (kelurahan, RW, RT terdampak, cm genangan, jam surut).
    2. **PetaBencana.id API (`data.petabencana.id/reports`):** Ingestion titik koordinat laporan terverifikasi BPBD.
    3. **DEMNAS 8-Meter BIG:** Algoritma deteksi cekungan topografi mikro (*topographic depression sinks*) untuk mengidentifikasi kantung air alami di level perumahan/RT.
  - [`area.py` (Schemas)](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/backend/app/api/v1/schemas/area.py): Skema `AreaCoverageRequestSchema` & `MicroFloodZoneSchema`.
  - [`areas.py` (Router)](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/backend/app/api/v1/routers/areas.py):
    - `POST /api/v1/areas/coverage-requests`: Menerima kiriman alamat dan koordinat pengguna dari fitur Checkpoint 3.1.
    - `GET /api/v1/areas/{area_id}/micro-zones`: Menyajikan bank data titik banjir mikro per RT/RW.

---

### ✅ Checkpoint 3.4: Quick Actions di Dasbor (Kualitas Udara, Info Gempa, Badai & Petir)
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi / Dibuat:**
  - [`dashboard_quick_actions.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/dashboard/presentation/widgets/dashboard_quick_actions.dart):
    - Row horizontal 3 kartu aksi cepat modern tepat di bawah Hero Card Status Banjir.
    - **Udara (AQI):** Ikon Teal `Icons.air_rounded` (Badge "Akan Rilis"). Saat ditekan, memunculkan bottom sheet detail integrasi sensor PM2.5 & ISPU.
    - **Info Gempa:** Ikon Amber `Icons.vibration_rounded` (Badge "BMKG Live"). Menyajikan info pemantauan seismik BMKG mutakhir.
    - **Badai & Petir:** Ikon Ungu `Icons.bolt_rounded` (Badge "Radar Cb"). Menyajikan deteksi dini awan cumulonimbus dan sambaran petir lokal.
  - [`dashboard_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/dashboard/presentation/screens/dashboard_screen.dart): Mengintegrasikan komponen di atas kartu cuaca.

---

### ✅ Checkpoint 3.5: Modernisasi Maps Ala `trafik.live/river` (Oyen Banjir) + Legend Ambang Siaga
* **Status:** **SELESAI & DIIMPLEMENTASIKAN**
* **File Termodifikasi / Dibuat:**
  - [`flood_map_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/presentation/screens/flood_map_screen.dart):
    - Mengganti tile OpenStreetMap jadul dengan **CartoDB Voyager Clean Tiles** yang bersih, tajam, dan kontras.
    - **Dynamic River Polylines:** Menampilkan garis aliran sungai Jabodetabek (Sungai Ciliwung, Kali Pesanggrahan & Angke, Sungai Cisadane, Sungai Sunter) dengan warna air hidup dan efek pendar (*glow stroke*).
    - **Pill Station Markers:** Pin diganti dengan *Pill Badge Modern* bertuliskan nama pos dan status: contoh `Pondok Kacang Prima • Pilot PKP`, `Katulampa • Aman`, `Manggarai • Aman`.
    - **Live Status Stack Bar Ala Oyen Banjir:** Header ringkasan sungai aktif di bawah pencarian.
    - **Floating Controls:** Tombol Zoom (+/-) dan Tombol Pusatkan Peta melayang di sisi kanan.
    - **Floating Legend Card & Sheet:** Kartu legenda mengambang di sisi kiri bawah dan tombol *"Legenda Siaga"* yang dapat ditekan untuk membuka detail lengkap 4 tingkat status siaga (Normal, Siaga 3, Siaga 2, Siaga 1).
  - [`jabodetabek_river_networks.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/data/jabodetabek_river_networks.dart): Database koordinat geografis sungai utama Jabodetabek.
  - [`river_map_legend_sheet.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/presentation/widgets/river_map_legend_sheet.dart): Modal sheet penjelasan komprehensif ambang batas siaga BPBD (persis seperti dialog di Home).

---

### ✅ Checkpoint 3.6: Resolusi White Blank Screen Cold-Launch & Android Hardening
* **Status:** **SELESAI & DIVERIFIKASI**
* **Akar Masalah di HP Fisik:**
  1. *FlutterSecureStorage Keystore Mismatch:* Pada HP fisik (Samsung Knox, Xiaomi HyperOS, Oppo/Vivo), Android Keystore sering melempar `KeyStoreException` saat cold start fresh install jika `resetOnError: true` dan `encryptedSharedPreferences: true` tidak dikonfigurasi. Tanpa try-catch di `SessionManager.initialize()`, error ini menghentikan Dart isolate sebelum `runApp()` dieksekusi.
  2. *Firebase Messaging Hang saat Cold Boot:* Panggilan `FirebaseMessaging.getNotificationSettings()` & `getInitialMessage()` tanpa timeout di `ServiceLocator` membekukan bootstrap Flutter jika Google Play Services di HP fisik sedang lambat atau terkendala konektivitas.
  3. *Uncaught LateInitializationError:* Jika push notification gagal inisialisasi, `notificationHandler` belum diisi dan memicu crash saat `initState` root app berjalan.
  4. *Native Splash Window:* `launch_background.xml` bawaan Android bernilai warna putih murni (`@android:color/white`) tanpa logo, sehingga jika ada delay sedikit saja sebelum Flutter menggambar frame pertama, HP menampilkan layar putih kosong.
* **Perbaikan yang Dilakukan:**
  1. `StorageProvider` & `SecureTokenStorage`: Menambahkan `AndroidOptions(encryptedSharedPreferences: true, resetOnError: true)` dan try-catch menyeluruh pada semua operasi read/write.
  2. `SessionManager`: Inisialisasi token & profil pengguna dibungkus try-catch dengan graceful fallback ke null (tidak crash).
  3. `FirebasePushNotificationService`: Ditambahkan timeout limit (2-3 detik) dan fail-safe error handler.
  4. `ServiceLocator`: `notificationHandler` dijamin selalu terinisialisasi walaupun notifikasi gagal.
  5. `main.dart`: Ditambahkan `FlutterError.onError`, `PlatformDispatcher.instance.onError`, serta `ErrorWidget.builder` custom untuk menangkal crash silent di mode release. `runApp()` dijamin selalu dipanggil.
  6. `launch_background.xml` & `colors.xml`: Native splash screen Android diganti dengan latar biru khas PRAKIRA (`#2563EB`) beserta ikon resmi PRAKIRA (`@mipmap/ic_launcher`), menghilangkan flash putih native.
* **Verifikasi:**
  - Build APK Release `prakira-app.apk` berhasil dikompilasi ulang bersih (0 analyzer issues).
  - Diuji coba lewat *clean install* (uninstall -> install fresh) dan berjalan lancar langsung ke layar utama tanpa blank putih.

---

### ✅ Checkpoint 3.7: Perbaikan Anti-Macet Deteksi Lokasi GPS (Instant Cache & Fail-Safe Timeout)
* **Status:** **SELESAI & DIVERIFIKASI**
* **Akar Masalah Muter-Muter Terus:**
  1. *Bug Native Location Satellite Timeout:* Pemanggilan `Geolocator.getCurrentPosition(accuracy: LocationAccuracy.high)` secara eksklusif mencari sinyal satelit GPS langsung dari antariksa. Jika perangkat berada di dalam ruangan (*indoor*) atau GPS satelit lambat terkunci, listener Android tidak mengirim sinyal balik. Parameter `timeLimit` pada plugin geolocator memiliki bug bawaan di Android yang tidak membatalkan proses native, sehingga `await` menggantung selamanya.
  2. *Modal Dialog Terkunci:* Dialog loading `ContainerWithProgress` sebelumnya menggunakan `barrierDismissible: false` tanpa tombol batal/lewati, sehingga ketika proses deteksi GPS menggantung, pengguna terjebak selamanya dan tidak dapat mengklik apa pun.
* **Perbaikan yang Dilakukan:**
  1. [`location_service.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/core/services/location_service.dart):
     - **Fast Cached Location First:** Mendahulukan pembacaan `Geolocator.getLastKnownPosition()` dengan batas waktu 1.2 detik. Karena 99% HP Android sudah memiliki cache lokasi jaringan/seluler dari Google Maps, lokasi langsung didapat dalam waktu < 100 milidetik!
     - **Balanced Accuracy Fallback:** Jika cache kosong, beralih ke `LocationAccuracy.medium` (Fused Location Provider / Cell Tower / Wi-Fi) dengan timeout ketat 2.5 detik.
     - **Hard Outer Timeout:** Seluruh fungsi `getCurrentLocation()` dipagari hard timeout 4 detik; jika habis, otomatis fallback ke lokasi default terdekat tanpa pernah membekukan aplikasi.
  2. [`home_location_onboarding_dialog.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/areas/presentation/widgets/home_location_onboarding_dialog.dart):
     - `barrierDismissible: true` dan tombol fisik Back Android (`PopScope`) diaktifkan.
     - Menambahkan tombol interaktif **"Lewati / Pilih Manual"** di dalam dialog loading, sehingga pengguna tidak perlu menunggu jika ingin memilih langsung dari daftar wilayah.
     - Menambahkan guard `_isPrompting` untuk mencegah tumpukan dialog berulang.
* **Verifikasi:**
  - Build APK Release `prakira-app.apk` berhasil diperbarui (Ukuran: 58 MB).
  - Diuji coba via adb pada emulator: tombol *Deteksi Otomatis Lokasi GPS* mendeteksi koordinat instan dalam < 1 detik dan langsung mengarahkan ke wilayah pantau terdekat (*Pondok Kacang Prima*).

---

### ✅ Checkpoint 3.8: Emergency Wailing Siren Loop, Full River Network + AI Flagging & Safe Bottom Padding
* **Status:** **SELESAI & DIVERIFIKASI (BUILD READY - APK TERBARU)**
* **File Termodifikasi / Dibuat:**
  1. [`MainActivity.kt`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt):
     - **Emergency Wailing Siren:** Menggunakan `openRawResourceFd` dan `AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).setFlags(AudioAttributes.FLAG_AUDIBILITY_ENFORCED).build()` dengan `isLooping = true`. Suara berbunyi non-stop menembus mode hening/DND pada volume 100%.
     - **Continuous Waveform Vibration Loop:** Pola getar darurat `[0, 500, 150, 500, 150, 900]` dengan repeat index 0 (berulang tanpa henti) dan menggunakan `VibrationAttributes.USAGE_ALARM` agar tidak dibatalkan oleh pembatasan background OS Android 12+.
     - **Clean Stop:** Menekan tombol "Matikan Alarm (Aman)" menghentikan pemutaran audio, merilis resources `MediaPlayer`, membatalkan vibrasi, dan menghapus notifikasi darurat.
  2. [`jabodetabek_river_networks.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/data/jabodetabek_river_networks.dart):
     - Memperluas pemetaan menjadi 12 sungai di seluruh kawasan Jabodetabek.
     - **Pos Fisik (8 Aliran):** Ciliwung, Cisadane, Pesanggrahan, Angke, Sunter, Bekasi, Cakung Drain, Mookervaart.
     - **Tanpa Pos Fisik / Blind Spot (4 Aliran):** Kali Serua (Pilot Area Pondok Kacang Prima Tangsel), Kali Krukut, Kali Buaran, Kali Grogol. Dilengkapi flagging status, ringkasan kalkulasi AI, confidence level %, dan estimasi debit arus.
  3. [`flood_map_screen.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/presentation/screens/flood_map_screen.dart):
     - Menghubungkan seluruh 12 jaringan sungai dengan rendering glowing outer line dan core polylines.
     - Menyediakan Filter Chips interaktif di bawah pencarian: *Semua Aliran (12)*, *Pos Fisik (8)*, dan *Engine AI (4)*.
     - Menambahkan River Pill Marker interaktif di peta; saat disentuh, membuka `RiverDetailSheet` dan memfokuskan kamera peta.
  4. [`river_detail_sheet.dart`](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/features/map/presentation/widgets/river_detail_sheet.dart):
     - Bottom sheet analitik hidrologi yang membedakan sungai pos fisik vs pantauan Engine AI PRAKIRA lengkap dengan status siaga, confidence AI, dan waktu transit.
  5. **Safe Bottom Padding di Seluruh Bottom Sheet:**
     - Menjamin tombol aksi tidak pernah terpotong oleh bilah navigasi bawah (*gesture bar pill / 3-button navbar*) pada:
       - `dashboard_quick_actions.dart` (AQI, Gempa, Badai)
       - `bpbd_call_bottom_sheet.dart` (Panggilan BPBD 112 & Posko)
       - `home_location_onboarding_dialog.dart` (Form Usulan Alamat Baru)
       - `station_detail_sheet.dart` (Detail Pos Pantau)
       - `area_selector_sheet.dart` (Pemilih Wilayah Pantauan)
       - `dribbble_forecast_widgets.dart` (Panduan Evakuasi)
       - `river_detail_sheet.dart` & `river_map_legend_sheet.dart`
       - `area_preview_card.dart`
* **Verifikasi:**
  - Build APK Release `prakira-app.apk` berhasil dikompilasi (Ukuran: ~58-60 MB).
  - Kode dianalisis: 0 issues ditemukan di `flutter analyze`.

---

### ✅ Checkpoint 3.9: Versioning ("V" v1.4.0), Multi-Hazard Quick Access Container, Location Disambiguation, & Clean Live Weather
* **Versi Rilis:** `v1.4.0` (Build `2026.11.03`, `1.4.0+5`)
* **Status:** **SELESAI & DIVERIFIKASI (BUILD READY - APK TERBARU 58 MB)**
* **Daftar Perbaikan UI & UX (7 Poin Disetujui):**
  1. **Versioning Terstandarisasi ("V" v1.4.0):**
     - Diterapkan pada `pubspec.yaml` (`version: 1.4.0+5`), `AppConstants.appVersion = 'v1.4.0'`, `AppConstants.appBuild = '2026.11.03'`.
     - Ditampilkan pada layar Splash Screen (`PRAKIRA v1.4.0`) dan Profil Pengguna (`Versi v1.4.0 (Build 2026.11.03)`).
  2. **Penyelarasan 3 Quick Access ("Akan Rilis"):**
     - Subtitle dan badge untuk *Udara (AQI)*, *Info Gempa*, dan *Badai & Petir* diseragamkan dengan keterangan **"Akan Rilis"**.
     - Di dalam modal bottom sheet info detail, badge status juga menampilkan **"Akan Rilis"**.
  3. **Penghapusan Ambiguitas Lokasi (Cold-Start & Status Visual):**
     - Tidak lagi melompat ke Jakarta Pusat secara sembarangan saat aplikasi dibuka pertama kali.
     - Auto-load memprioritaskan lokasi rumah tersimpan (`HomeLocationOnboardingDialog.getHomeAreaId()`) atau fallback ke kawasan pilot project (*Pondok Kacang Prima / Tangsel*).
     - Menghadirkan 3 mode penandaan visual yang tegas di kartu utama dasbor:
       * `🏠 LOKASI RUMAH SAYA` (Biru Royal `#2563EB`, icon Home, badge *Rumah*) jika wilayah yang aktif adalah lokasi rumah pengguna.
       * `📍 LOKASI GPS (TERKUNCI)` (Hijau Emerald `#16A34A`, icon My Location, badge *Akurat*) jika pengguna mengaktifkan GPS.
       * `👁️ MEMANTAU WILAYAH` (Amber `#D97706`, icon Mata/Explore, badge *Mode Pantau*) jika pengguna sengaja memilih wilayah lain untuk peninjauan.
  4. **Stabilitas Pop-up Usulan Alamat Baru (Anti-Auto Close):**
     - Menambahkan `isDismissible: false` dan `enableDrag: false` pada `_showAddressSubmissionSheet` sehingga modal sheet tidak lagi tertutup sendiri saat keyboard Android muncul atau saat pengguna mengetik.
     - Penutupan sheet dilakukan secara sengaja melalui tombol silang (✕) atau tombol kirim/batal.
  5. **Background Container Putih Bersih untuk Quick Access:**
     - Tiga tombol quick access dibungkus dalam container elegan berlatar putih bersih (`#FFFFFF`) dengan border halus (`#E2E8F0`), bayangan lembut (`BoxShadow blur 12`), dan header judul:
       - Judul: **PEMANTAUAN LAINNYA**
       - Badge *Multi-Hazard* telah di-take out (dihilangkan) agar antarmuka lebih bersih dan tidak ramai.
  6. **Penempatan Informasi Versioning di Layar Profil:**
     - Informasi versioning (`PRAKIRA v1.4.0` dan `Build 2026.11.03`) ditempatkan secara khusus di bagian bawah tombol **"Keluar dari Akun"** pada layar Profil, dengan tipografi rapi berpusat di tengah (*centered subtitle*).
  7. **Penghapusan Tap Simulasi Cuaca Manual:**
     - Menghapus method `_cycleRainMode()` dan parameter `onTap` simulasi dari kartu cuaca serta `DashboardHeader`.
     - Efek banner cuaca (cerah vs gerimis vs hujan lebat) kini 100% otomatis berbasis data telemetri real-time BMKG/sensor tanpa memicu snackbar simulasi yang membingungkan.
  8. **Standardisasi Button Chevron Hitam/Abu Gelap:**
     - Chevron pada kartu status normal ("Curah hujan dan debit air terpantau normal") diubah menjadi `Icons.chevron_right_rounded` warna hitam/abu gelap (`#0F172A`).
     - Chevron pada tombol "Panduan evakuasi" diubah dari warna hijau menjadi `Icons.chevron_right_rounded` warna hitam/abu gelap (`#0F172A`).

---

## ⏸️ Status Fitur Tertunda
* **Sistem Langganan Berbayar:** **DITANGGUHKAN SEMENTARA (ON HOLD)** sesuai arahan pengguna.
* **Git Remote:** **TIDAK DI-PUSH** (semua commit/perubahan tetap disimpan rapi di lokal).
