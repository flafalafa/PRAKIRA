# PRAKIRA — DOKUMENTASI CHECKPOINT PROYEK

**Tanggal Checkpoint:** 22 Oktober 2026  
**Status Baseline Git:** Branch `main` (Last Commit: `ed19b32`)  
**Penulis / Validator:** Antigravity AI Pair Programmer & Project Team  
**Dokumen Referensi:** [AUTH_FLOW_ZERO_BUDGET.md](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/docs/AUTH_FLOW_ZERO_BUDGET.md), [HYDROLOGICAL_SIMULATION_ENGINE.md](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/docs/HYDROLOGICAL_SIMULATION_ENGINE.md), [UX_FLOW_V2.md](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/docs/UX_FLOW_V2.md), [SSO_ARCHITECTURE.md](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/docs/architecture/SSO_ARCHITECTURE.md)

---

## 1. Ringkasan Eksekutif

Dokumentasi ini merupakan **titik acuan (checkpoint)** kondisi arsitektur, basis kode, dan konfigurasi proyek **PRAKIRA** (Sistem Prediksi & Peringatan Dini Banjir Jabodetabek) per 22 Oktober 2026.

Pada checkpoint ini, dua kendala kritis telah berhasil diselesaikan secara menyeluruh:
1. **Kendala Konektivitas Dasbor Mobile ("No internet connection")**: Resolusi integrasi port host machine dengan Android Emulator.
2. **Koreksi Cacat Logika Hidrologi ("Cuaca Cerah tapi Muncul Peringatan Waspada 55%")**: Eliminasi anomali *upstream-downstream*, perbaikan duplikasi stasiun DSDA, dan penyesuaian korelasi curah hujan terhadap prediksi luapan air.

---

## 2. Riwayat Insiden & Resolusi Detail

### Insiden 1: Dasbor Gagal Memuat (*Error: No internet connection*)

* **Gejala Tampilan**:
  Pada layar Dasbor muncul ikon tanda seru merah besar bertuliskan *"Gagal Memuat Dasbor"* dengan subteks *"No internet connection"* dan tombol *"Coba Lagi"*. Sapaan pengguna di header (*"Selamat siang, test3 👋"*) berhasil muncul karena tersimpan di local cache session.
* **Akar Masalah**:
  1. Server backend FastAPI di host Mac (`http://localhost:8000`) sedang **tidak aktif / mati** (`lsof -i :8000` kosong).
  2. Android emulator mengakses backend melalui `http://10.0.2.2:8000/api/v1/areas`.
  3. Karena port 8000 tidak merespons, soket mengembalikan penolakan koneksi (`ECONNREFUSED`).
  4. Pada kode interceptor [network_exceptions.dart:L104](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile/lib/core/errors/network_exceptions.dart#L104), exception tipe `DioExceptionType.connectionError` dipetakan secara default ke `NoInternetException` ("No internet connection").
* **Solusi**:
  1. Menjalankan server FastAPI backend: `.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload`.
  2. Database PostgreSQL lokal (`localhost:5432`) dalam kondisi normal dan memiliki 39 data wilayah aktif.
  3. Setelah server berjalan, penekanan tombol *"Coba Lagi"* langsung memuat data secara sukses.

---

### Insiden 2: Malfunction Prediksi Banjir Saat Cuaca Cerah (*False Alarm 55%*)

* **Gejala Tampilan**:
  Pada wilayah **Cilandak**, kartu utama menampilkan banner oranye bertuliskan **"RISIKO BANJIR SEDANG: Waspada Banjir (55%)"** dan badge **"Waspada dalam 1 jam ke depan"**, padahal:
  * Cuaca di lokasi: **Cerah (33°C)**
  * Curah hujan saat ini: **0,0 mm/jam**
  * Prakiraan hujan 1 jam ke depan: **0,0 mm**
  * Pos Katulampa dan Depok berstatus **Normal**.
* **Akar Masalah**:
  1. **Cacat Arah Aliran Air (Upstream vs Downstream)**:
     Di [flood_calculator.py](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/app/domain/services/flood_calculator.py), terdapat logika pemaksaan: jika Manggarai berjarak `< 12 km` dan tidak berstatus normal, maka Manggarai dipaksa menjadi `primary_station`. Padahal Cilandak berada di **Hulu (~35 mdpl)** dan Manggarai berada di **Hilir (~10 mdpl)**. Air di Manggarai tidak bisa mengalir menanjak 30 meter sejauh 4,5 km ke Cilandak. Kawasan Cilandak sesungguhnya dilintasi DAS Kali Krukut, bukan Kali Ciliwung hilir.
  2. **Duplikasi Stasiun Baseline dengan Status Siaga 3 Palsu**:
     Modul kolektor [dsda/client.py](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/app/collectors/providers/dsda/client.py) memiliki data fallback statis yang menduplikasi stasiun Manggarai dengan nilai 620 cm dan status hardcoded `"SIAGA 3"`. Padahal ambang batas Siaga 3 resmi Manggarai adalah **750 cm** (sehingga 620 cm seharusnya NORMAL).
  3. **Desensitisasi Curah Hujan Lokal**:
     Kalkulator hidrologi belum memberikan proteksi (*gating*) bahwa genangan/banjir lokal **mustahil terjadi** jika curah hujan adalah 0 mm/jam dan tidak ada banjir kiriman dari stasiun hulu yang meluap.
* **Solusi yang Diterapkan**:
  1. Menghapus override sepihak Pintu Air Manggarai pada [flood_calculator.py](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/app/domain/services/flood_calculator.py). Setiap kawasan kini menggunakan stasiun sungai/pompa lokal yang sebenarnya (Cilandak sekarang merujuk ke **Rumah Pompa Kemang 2** dan **Kali Krukut**).
  2. Memperbaiki baseline stasiun di [dsda/client.py](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/app/collectors/providers/dsda/client.py) agar ambang batas sesuai standar resmi DSDA DKI Jakarta dan tidak menduplikasi stasiun yang sudah ada di feed real-time.
  3. Memperketat korelasi cuaca cerah: jika tidak ada hujan lokal dan aliran hulu normal, tingkat risiko dipatok pada **RENDAH (15%, STATUS: NORMAL, Aman)**.
* **Hasil Verifikasi Ulang**:
  * Status Cilandak: **RENDAH / STATUS: NORMAL (15%)**
  * Headline: **Kondisi Aman**
  * Label 1 Jam: **✅ DIPREDIKSI AMAN DALAM 1 JAM KEDEPAN**
  * Stasiun Terkait: **Rumah Pompa Kemang 2 (17,8 cm — Normal & Stabil)**

---

## 3. Status Integrasi Google Console & Firebase

| Komponen | Lokasi File | Status |
|---|---|---|
| **Android Services Config** | [google-services.json](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile/android/app/google-services.json) | Package: `com.prakira.app`, Project: `prakira-ae04c` |
| **iOS Services Config** | [GoogleService-Info.plist](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile/ios/Runner/GoogleService-Info.plist) | Bundle ID: `com.prakira.app`, Inverted URL Scheme terdaftar |
| **Backend Service Account** | `backend/prakira-firebase-adminsdk.json` | Terkoneksi di [backend/.env](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/.env) (`FIREBASE__ENABLED=true`) |
| **Backend SSO Endpoint** | `POST /api/v1/auth/sso` | Verifikasi token gratis ke Google tokeninfo (Zero Budget) |
| **Mobile Google Sign-In** | [login_screen.dart](file:///Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile/lib/features/auth/presentation/screens/login_screen.dart) | Menggunakan `serverClientId` Web Client ID Google |

> [!IMPORTANT]
> **Checklist Firebase Console untuk Uji Coba Android:**
> Pastikan SHA-1 debug keystore mesin lokal telah didaftarkan di **Firebase Console** -> **Project Settings** -> **Android App (`com.prakira.app`)**:
> * **SHA-1**: `01:28:1F:23:5F:25:F0:95:D6:FE:D4:0F:7C:29:AA:F6:1E:57:96:92`
> * **SHA-256**: `FE:7E:53:DA:FF:62:23:34:DD:D1:86:28:21:DA:75:7D:C4:F5:AF:EC:D0:89:FC:C7:45:66:B9:1F:9A:3E:E5:F9`

---

## 4. Panduan Menjalankan Sistem (*Run Guide*)

Jika Anda melanjutkan pengerjaan proyek di lain waktu, jalankan langkah berikut:

### Langkah 1: Pastikan Database PostgreSQL Aktif
```bash
# Periksa apakah postgresql sedang berjalan
lsof -i :5432
```

### Langkah 2: Jalankan Backend FastAPI
```bash
cd "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend"
.venv/bin/uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
*Verifikasi cepat*: Buka terminal lain dan ketik `curl http://127.0.0.1:8000/api/v1/health/live`. Respon harus mengembalikan status `"status": "alive"`.

### Langkah 3: Jalankan Aplikasi Flutter Mobile
```bash
cd "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile"
flutter run
```

---

## 5. Ringkasan Status Pengujian (*Test Health*)

* **Mobile (Flutter)**:
  * Perintah: `flutter test`
  * Status: **26 / 26 PASSED (100%)**
  * Cakupan: Network Envelope, Interceptors, Theme, Area Repository, Auth Flow, Component Widgets.
* **Backend (Python)**:
  * Perintah: `.venv/bin/python3 -m pytest tests/test_live_conditions_and_calculator.py`
  * Status: **2 / 2 PASSED (100%)**
  * Cakupan: Live Telemetry DSDA + Open-Meteo Weather + FloodLikelihoodCalculator.
