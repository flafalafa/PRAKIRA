# PRAKIRA — Brief Produk untuk Diskusi Strategis

> Dokumen ini disusun dari isi repo `flafalafa/PRAKIRA` per **9 Desember 2026** (28 commit, sejak 28 Agustus 2026), termasuk kode backend, aplikasi mobile, dan folder `docs/` serta `research/`. Tujuannya supaya bisa langsung dipakai sebagai konteks diskusi dengan Claude tentang **posisi produk saat ini dan arah pengembangan berikutnya**.

---

## 1. Ringkasan Satu Paragraf

**PRAKIRA** adalah aplikasi peringatan dini banjir *hyper-local* untuk warga Jabodetabek. Bedanya dengan aplikasi cuaca biasa: PRAKIRA tidak menjawab *"apakah akan hujan?"*, tetapi *"apakah rumah saya akan kebanjiran, kapan, seberapa dalam, dan apa yang harus saya lakukan sekarang?"*. Sistem menggabungkan tinggi muka air pintu air (DSDA DKI), cuaca BMKG/OpenWeather, radar hujan (RainViewer), topografi (DEMNAS), dan data historis banjir untuk menghasilkan skor risiko, perkiraan waktu kedatangan (ETA), estimasi kedalaman, rekomendasi tindakan, dan penjelasan *mengapa* prediksi itu muncul (*explainable*). Saat ini aplikasi berada di **v1.4.0**, Android-first, dengan area pilot **Pondok Kacang Prima / Pondok Aren, Tangerang Selatan**.

---

## 2. Masalah yang Diselesaikan

| Masalah | Kondisi Saat Ini | Jawaban PRAKIRA |
|---|---|---|
| Informasi banjir datang terlambat | Warga tahu setelah air masuk garasi | Peringatan **≥ 2 jam sebelumnya** (target PRD) |
| Info terlalu umum | "Jakarta Selatan Siaga 2" | Risiko per lokasi rumah/RT |
| Tidak tahu harus berbuat apa | Panik saat air sudah naik | Rekomendasi bertahap: pantau → siapkan barang → pindahkan motor/mobil → evakuasi |
| Tidak percaya pada prediksi | Prediksi tanpa alasan | Penjelasan faktor penyebab + *confidence score* |

**Prinsip produk (dari `PROJECT.md`):** *Setiap fitur harus menjawab: "Apakah ini membantu pengguna bersiap sebelum banjir?" Jika tidak, jangan dibangun.*

---

## 3. Target Pengguna (Persona dari PRD)

1. **Budi — Pemilik rumah, 35 th, Pondok Aren.** Punya 1 mobil + 2 motor, sering terlambat memindahkan kendaraan. Butuh: *"Rumah Anda berisiko banjir dalam 2 jam."*
2. **Pak Rahmat — Ketua RT, 50 th, Pondok Kacang Prima.** Bertanggung jawab atas 50 KK, harus memutuskan kapan menyalakan sirene dan membagi karung pasir. Butuh: dasbor risiko lingkungan + tinggi air sungai.
3. **Siti — Relawan LSM, 28 th.** Butuh peta prediksi area terdalam untuk menempatkan perahu karet.

**Metrik keberhasilan (PRD):** akurasi true-positive > 85%, *lead time* ≥ 2 jam, uptime 99,9% saat musim hujan, 10.000 pengguna aktif di Tangsel (Fase 1), latensi notifikasi < 60 detik.

---

## 4. Fitur yang Sudah Berjalan (v1.4.0 + pembaruan 9 Des 2026)

### 4.1 Autentikasi & Sesi
- Login/Register email, verifikasi email, lupa/reset password, Google Sign-In.
- Sesi persisten (tidak auto-logout) — **diperbaiki 9 Des:** fresh install kini wajib login dulu (token wajib ada, `allowBackup=false`, guard instalasi baru).
- **Halaman Login baru bergaya iOS** (gradien lembut, orb animasi, kartu *frosted glass*, input bersih, animasi tekan tombol); field email/password kosong untuk uji dengan akun asli.
- Popup logout rata tengah dengan warna utama aplikasi (biru `#2563EB`).

### 4.2 Dashboard / Home
- Header banner dinamis berdasarkan waktu (pagi/siang/sore/malam) dan cuaca (cerah/gerimis/hujan lebat dengan efek hujan animasi).
- **Hero card status banjir:** probabilitas %, tier (Aman/Waspada/Bahaya), stasiun acuan, tren air, ETA, estimasi kedalaman, panduan evakuasi.
- Kartu cuaca real-time + prakiraan per jam, grafik tinggi muka air pintu air (dropdown stasiun).
- Carousel wilayah pantauan + pemilih wilayah per provinsi/kota (Banten, DKI, Jawa Barat).
- *Quick actions* multi-hazard (AQI, Gempa, Badai/Petir) — berlabel **"Akan Rilis"**.
- **Baru 9 Des — Konfirmasi 2 lapis saat pertama masuk Home:**
  1. Izin notifikasi peringatan dini.
  2. Lokasi terkini — **seluruh Jabodetabek diizinkan**, nama daerah asli diambil via **OpenStreetMap Nominatim**. Jika daerah belum punya data sensor langsung, tetap tampil lokasi real + "referensi data PRAKIRA terdekat (X km)" + tombol usulan prioritas data daerah.
- Strip status "Notifikasi Aktif / Lokasi Real Aktif" di Home.

### 4.3 Peta Sungai
- Tile CartoDB Voyager, 12 koridor sungai Jabodetabek dengan garis *glow*.
  - **8 dengan pos fisik:** Ciliwung, Cisadane, Pesanggrahan, Angke, Sunter, Bekasi, Cakung Drain, Mookervaart.
  - **4 *blind spot* (estimasi AI):** Kali Serua (area pilot PKP), Krukut, Buaran, Grogol.
- Filter chip (Semua / Pos Fisik / Engine AI), pill marker stasiun, legenda ambang siaga (Normal, Siaga 3/2/1), *bottom sheet* detail hidrologi.

### 4.4 Darurat & Profil
- **Alarm sirine native Android** (853+960 Hz, volume alarm 100%, menembus mode senyap/DND, getar looping) sampai pengguna menekan "Matikan Alarm (Aman)".
- Panggilan cepat **BPBD multi-wilayah** (8 posko Jabodetabek + 112).
- Menu lokasi rumah, uji coba alarm, versi aplikasi.

### 4.5 Backend (sudah di-deploy)
- FastAPI di VPS IDCloudHost Jakarta (`103.193.177.88:8000`), Docker, skrip deploy otomatis (`auto_deploy.py`, `deploy_to_vps.sh`).
- 50+ endpoint REST: auth, areas, predictions, alerts, notifications, devices, flood_status, live conditions, data.
- Endpoint baru Tahap 3: `POST /areas/coverage-requests` (usulan alamat warga), `GET /areas/{id}/micro-zones` (bank data banjir mikro RT/RW).
- Push notification via **Firebase Cloud Messaging** dengan scheduler, preferensi, *quiet hours*.

---

## 5. Arsitektur & Teknologi

```mermaid
flowchart LR
    subgraph Sumber["Sumber Data Eksternal"]
        DSDA["DSDA DKI - Tinggi Muka Air Pintu Air"]
        BMKG["BMKG - Cuaca"]
        OWM["OpenWeather"]
        RV["RainViewer - Radar"]
        DEM["DEMNAS BIG - Elevasi 8m"]
        HIST["Data Historis Banjir + Open Data DKI + PetaBencana"]
    end

    subgraph Backend["Backend FastAPI - VPS Jakarta"]
        COL["Collectors per Provider"]
        PIPE["Pipeline: validasi, normalisasi, enrichment, quality"]
        PRED["Prediction: FloodLikelihoodCalculator + MultiDisasterMLModel + Explainer"]
        NOTIF["Notification Engine + Scheduler"]
        DB[("PostgreSQL / PostGIS / Redis")]
    end

    subgraph Mobile["Aplikasi Flutter - Android"]
        UI["Dashboard, Peta, Alarm, Profil"]
        LOC["GPS + OSM Nominatim"]
    end

    Sumber --> COL --> PIPE --> PRED --> NOTIF
    PRED --> DB
    NOTIF -- FCM --> Mobile
    Mobile -- REST --> Backend
```

| Lapisan | Teknologi |
|---|---|
| Mobile | Flutter (Android-first), Clean Architecture per fitur, service locator DI, `ChangeNotifier` controllers, `flutter_map`, `geolocator`, `firebase_messaging`, `google_sign_in`, `flutter_secure_storage` |
| Native Android | Kotlin `MainActivity` untuk sirine/getar darurat via MethodChannel |
| Backend | Python, FastAPI, Pydantic, SQLAlchemy, Alembic, Unit of Work + Repository pattern, rate limiting, RBAC |
| Data | PostgreSQL + PostGIS, Redis (cache), Supabase (opsi) |
| AI/ML | scikit-learn (GradientBoostingRegressor, RandomForestClassifier), dataset `historical_flood_indonesia.json` (~555 KB), rule engine |
| Infra | Docker, VPS IDCloudHost, GitHub Actions CI |

**Roadmap mesin keputusan (dari `FLOOD_DECISION_ENGINE.md`):** V1 Rule-based → V2 Simulasi hidrologi → V3 ML-assisted → V4 Hibrida hidrologi + AI → V5 *Self-learning flood intelligence*.

---

## 6. Cara Prediksi Bekerja Saat Ini (Kondisi Riil di Kode)

> [!IMPORTANT]
> Bagian ini sengaja ditulis jujur berdasarkan kode, bukan hanya dokumen, karena ini paling penting untuk didiskusikan.

1. **Live conditions** (`live_conditions_service.py`) mengambil data **nyata** dari DSDA DKI (`poskobanjir.dsdadki.web.id`) dan layanan cuaca, lalu menghitung probabilitas dengan `FloodLikelihoodCalculator` (berbasis aturan: jarak ke pintu air, tren tinggi air, curah hujan, kecepatan aliran, waktu transit). Hasil di-cache.
2. **Grafik riwayat tinggi air** dibuat dari `_generate_history_points(current, prev, trend)` — artinya titik-titik grafik **disintesis dari nilai saat ini dan sebelumnya**, belum berasal dari riwayat time-series yang tersimpan.
3. **Model ML** (`MultiDisasterMLModel`) dilatih saat inisialisasi dari dataset historis, dengan split waktu (latih ≤ 2023, uji ≥ 2024). Untuk data yang hilang, model mengisi dengan **nilai prior tetap** (misal curah hujan 25 mm, tinggi air 110 cm) — perlu dievaluasi apakah klaim "imputasi dengan confidence ≥ 90%" bisa dipertanggungjawabkan.
4. **Sungai *blind spot*** (termasuk **Kali Serua di area pilot**) dihitung dengan pendekatan rasional $Q = C \times I \times A$ terhadap kapasitas palung sungai: > 70% Siaga 3, > 85% Siaga 2, > 100% Siaga 1. Data koordinat sungai ada di file statis `jabodetabek_river_networks.dart`.
5. **DSDA hanya mencakup pos DKI Jakarta.** Area pilot di Tangsel justru tidak punya pos telemetri resmi langsung → prediksi di area pilot paling bergantung pada estimasi.

---

## 7. Status Pekerjaan & Celah

### Sudah ✅
Repositori & dokumentasi lengkap (PRD, arsitektur, EDA, database, decision engine, simulasi hidrologi, deployment, Play Store guide, 80+ dokumen implementasi task), backend ter-deploy, aplikasi Android build siap (APK ~58 MB), notifikasi FCM, peta sungai, alarm darurat, onboarding lokasi Jabodetabek.

### Belum ⏳
| Item | Catatan |
|---|---|
| Domain `api.prakira.id` + HTTPS | Saat ini HTTP polos ke IP (`usesCleartextTraffic=true`) — penghalang rilis Play Store & keamanan token |
| Rilis Google Play Store | Panduan sudah ada, belum dieksekusi |
| Radar hujan di aplikasi | Collector RainViewer ada di backend, belum tampil di app |
| Timeline banjir (kapan naik/surut) & riwayat banjir | Ada di PRD, belum dibangun |
| Crowdsourcing laporan + foto warga | Dirancang (T-1302/T-1303), belum dibangun |
| Backtesting akurasi terhadap kejadian banjir nyata | **Belum ada bukti terukur** bahwa target > 85% dan lead time ≥ 2 jam tercapai |
| Sistem langganan berbayar | Ditangguhkan |
| iOS & Web | Firebase belum dikonfigurasi untuk web; Google Sign-In web butuh client ID |

### Catatan teknis yang perlu dibersihkan
- Backend punya banyak lapisan abstraksi (registry, validation framework, scheduler ganda) — kuat secara arsitektur, tetapi berisiko memperlambat iterasi produk tahap awal.
- File tes/eksperimen di root backend (`scratch_bmkg.py`, `mock_pip.py`, `prakira_dev.db`, `logfile`) sebaiknya dirapikan.
- 2 test tema gagal di environment test karena `google_fonts` mengambil font dari internet.

---

## 8. Lanskap & Pembeda

Pemain yang relevan untuk dibandingkan (perlu dicek ulang status/cakupan terbarunya):
- **PetaBencana.id** — peta laporan banjir crowdsourcing (via media sosial/chatbot).
- **Info BMKG** — cuaca & peringatan dini cuaca resmi.
- **JAKI / Pantau Banjir DKI (poskobanjir DSDA)** — status pintu air & genangan Jakarta.
- **InaRISK (BNPB)** — peta risiko bencana statis.
- **Google Flood Hub** — prakiraan banjir sungai berbasis AI (cakupan wilayah Indonesia perlu dicek).

**Pembeda PRAKIRA yang bisa dipertahankan:** fokus *hyper-local* per rumah/RT, ETA + rekomendasi tindakan konkret (pindahkan kendaraan), penjelasan yang mudah dipahami, alarm darurat yang benar-benar membangunkan warga di malam hari, dan perhatian khusus pada area *blind spot* di luar DKI (Tangsel, Bekasi, Depok, Bogor).

---

## 9. Insight: PRAKIRA Bisa Dibawa ke Mana Lagi?

### A. Fondasi yang Harus Dikuatkan Dulu (Paling Penting)
1. **Bukti akurasi (backtesting).** Uji prediksi terhadap kejadian banjir besar Jabodetabek (mis. awal 2020, 2024, 2025) dan musim hujan berjalan: hitung true/false positive, lead time rata-rata. Tanpa angka ini, semua jalur monetisasi B2B/B2G akan sulit.
2. **Miliki data sendiri di area pilot.** Kali Serua tidak punya pos resmi → pasang **sensor tinggi air murah** (ultrasonik + ESP32/LoRa, ~Rp1–3 juta per titik) atau kamera dengan computer vision pembaca papan duga. Ini mengubah PRAKIRA dari "agregator data publik" menjadi **pemilik data unik**.
3. **Simpan time-series nyata** (tinggi air, curah hujan, prediksi vs kejadian) — dasar Learning Engine dan grafik yang jujur.
4. **HTTPS + domain + rilis Play Store** — prasyarat kepercayaan pengguna dan pertumbuhan organik.

### B. Ekspansi Produk Konsumen (B2C)
- **Laporan warga 30 detik + foto geotag** → *ground truth* untuk melatih model, sekaligus fitur sosial.
- **Integrasi WhatsApp/Telegram** — di Indonesia info banjir menyebar di grup WA RT/perumahan; bot yang mengirim peringatan ke grup bisa jadi kanal distribusi paling kuat.
- **Mode keluarga** — pantau rumah orang tua/anak di wilayah lain.
- **Rute aman** — hindari jalan tergenang untuk perjalanan pulang.
- **Timeline banjir** — kapan air naik, puncak, dan surut (memudahkan keputusan kembali ke rumah).

### C. Lapisan Komunitas (B2B2C)
- **Dasbor Ketua RT/RW & pengelola perumahan** — tombol sirene lingkungan, broadcast warga, checklist karung pasir/pompa.
- **Kemitraan developer perumahan & estate management** (mis. kawasan BSD, Bintaro, Alam Sutera) — layanan berlangganan untuk penghuni.

### D. Bisnis & Pemerintah (B2B / B2G)
| Segmen | Nilai yang Dijual |
|---|---|
| **Asuransi** (kendaraan & properti) | Skor risiko per alamat, **asuransi mikro parametrik** (klaim otomatis jika tinggi air melewati ambang) |
| **Bank / KPR & portal properti** | Skor risiko banjir per listing/agunan |
| **Logistik, ojol, armada** | Peringatan rute & relokasi armada sebelum banjir |
| **Mal, parkir, gudang, pabrik** | Peringatan relokasi kendaraan/stok |
| **BPBD & Pemda** (Tangsel dulu) | Dasbor operasional, identifikasi titik drainase tersumbat, prioritas pompa |
| **Developer lain** | **Flood Risk API** berbayar |

### E. Ekspansi Wilayah & Bahaya
- Wilayah: lengkapi Bodetabek → kota rawan banjir lain (Semarang—banjir rob, Bandung Selatan, Medan, Samarinda, Palembang).
- Multi-hazard (AQI, gempa, petir, longsor) sudah disiapkan di UI — **sebaiknya ditahan** sampai inti banjir terbukti akurat, agar fokus tidak pecah.

---

## 10. Risiko Utama

1. **Kepercayaan:** satu kejadian banjir yang terlewat atau alarm palsu berulang bisa membuat pengguna uninstall (*alert fatigue*).
2. **Ketergantungan data pihak ketiga:** DSDA/BMKG bisa berubah format atau mati tanpa pemberitahuan.
3. **Tanggung jawab hukum:** prediksi keselamatan publik butuh disclaimer jelas dan, idealnya, koordinasi/endorsement dari BPBD/BMKG.
4. **Biaya infrastruktur** saat lonjakan trafik musim hujan (target 10x beban).
5. **Kapasitas tim:** cakupan dokumentasi dan arsitektur besar dibanding kecepatan validasi di lapangan.

---

## 11. Pertanyaan Diskusi untuk Claude

1. Dari jalur B2C, komunitas RT, asuransi, B2G, dan API — mana yang paling realistis dijadikan **model bisnis pertama** untuk tim kecil, dan kenapa?
2. Bagaimana merancang **backtesting** yang kredibel dengan data publik terbatas (DSDA, PetaBencana, berita, laporan BPBD)?
3. Apakah investasi **sensor IoT sendiri** di Kali Serua lebih bernilai dibanding memperbaiki model berbasis data publik?
4. Bagaimana strategi **mengurangi alarm palsu** tanpa melewatkan kejadian berbahaya (pengaturan ambang, confidence, tiered alert)?
5. Bagaimana PRAKIRA sebaiknya **berposisi terhadap PetaBencana, Info BMKG, JAKI, dan Google Flood Hub** — bersaing, melengkapi, atau bermitra?
6. Apa strategi **go-to-market** paling efektif di Tangsel (grup WA RT, developer perumahan, kelurahan, BPBD)?
7. Fitur apa yang harus **dipangkas atau ditunda** agar tim fokus pada inti nilai produk?
8. Bagaimana menyusun **disclaimer & tata kelola tanggung jawab** untuk aplikasi peringatan dini keselamatan publik?
9. Metrik apa yang paling tepat sebagai *north star* (pengguna aktif, lead time, akurasi, jumlah kendaraan terselamatkan)?

---

## 12. Prompt Pembuka yang Bisa Langsung Ditempel ke Claude

```text
Saya sedang membangun PRAKIRA, aplikasi peringatan dini banjir hyper-local untuk Jabodetabek
(Flutter Android + FastAPI di VPS Jakarta). Fokusnya menjawab "apakah rumah saya akan kebanjiran,
kapan, seberapa dalam, dan apa yang harus saya lakukan" — bukan sekadar prakiraan hujan.

Kondisi saat ini (v1.4.0): login email/Google, dashboard risiko banjir (probabilitas, ETA,
estimasi kedalaman, rekomendasi evakuasi), peta 12 sungai Jabodetabek (8 berpos telemetri DSDA,
4 blind spot diestimasi Q=C·I·A), alarm sirine native Android, push FCM, onboarding lokasi real
seluruh Jabodetabek via OpenStreetMap. Data: DSDA DKI (tinggi muka air), BMKG/OpenWeather,
RainViewer, DEMNAS, data historis banjir. Prediksi live masih rule-based; ada model scikit-learn
yang dilatih dari dataset historis tetapi belum ada backtesting akurasi terhadap kejadian nyata.
Area pilot (Pondok Kacang Prima, Tangsel / Kali Serua) justru tidak punya pos telemetri resmi.
Belum ada: HTTPS/domain, rilis Play Store, crowdsourcing laporan warga, timeline banjir.

Target PRD: akurasi >85%, lead time ≥2 jam, 10.000 pengguna aktif di Tangsel.
Persona: pemilik rumah & kendaraan, ketua RT, relawan bencana.

Bantu saya berpikir kritis: (1) apa prioritas 3 bulan ke depan, (2) model bisnis pertama yang
paling realistis untuk tim kecil, (3) cara membuktikan akurasi, (4) posisi terhadap PetaBencana,
Info BMKG, JAKI, dan Google Flood Hub, (5) fitur apa yang sebaiknya dipangkas.
Tolong tantang asumsi saya, jangan hanya mengiyakan.
```
