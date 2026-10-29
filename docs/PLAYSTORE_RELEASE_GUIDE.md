# PANDUAN LENGKAP RILIS PUBLIK PRAKIRA KE GOOGLE PLAY STORE

Dokumen ini memuat panduan langkah-demi-langkah (*step-by-step*) komprehensif untuk membawa sistem **PRAKIRA** dari lingkungan pengembangan lokal ke tahap produksi publik di **Google Play Store**.

---

## DAFTAR ISI
1. [Bagian 1: Deploy Backend ke Server Online Publik (VPS / Cloud)](#bagian-1-deploy-backend-ke-server-online-publik)
2. [Bagian 2: Membuat Release Signing Key (key.jks) & Konfigurasi Gradle](#bagian-2-membuat-release-signing-key-keyjks)
3. [Bagian 3: Pendaftaran Akun Google Play Console Developer ($25)](#bagian-3-pendaftaran-akun-google-play-console-developer)
4. [Bagian 4: Halaman Kebijakan Privasi (Privacy Policy) Gratis](#bagian-4-halaman-kebijakan-privasi-privacy-policy)
5. [Bagian 5: Aset Grafis & Copywriting Play Store Listing](#bagian-5-aset-grafis--copywriting-play-store-listing)

---

## BAGIAN 1: DEPLOY BACKEND KE SERVER ONLINE PUBLIK

Agar aplikasi mobile PRAKIRA dapat diakses oleh masyarakat umum di manapun berada (tanpa tergantung pada laptop lokal), backend FastAPI + PostgreSQL + ML Model harus berjalan di server cloud 24/7.

### Rekomendasi Infrastruktur Hemat Biaya (Zero/Low Budget)
* **Pilihan Terbaik:** VPS Linux (Ubuntu 22.04 atau 24.04 LTS).
  * Penyedia lokal/global: IDCloudHost, Niagahoster, DomaiNesia, DigitalOcean ($4–$6/bulan), Hetzner (€3.5/bulan).
  * Spesifikasi minimum: 1 vCPU, 2 GB RAM, 25 GB SSD.
* **Domain:** Beli domain murah (misal: `prakira.id`, `prakira.my.id` sekitar Rp 15.000–Rp 100.000/tahun).

---

### Langkah 1.1: Persiapan Server VPS Baru
Setelah VPS aktif dan Anda mendapatkan alamat IP publik server (contoh: `103.150.x.x`):

```bash
# 1. Login ke server via terminal
ssh root@103.150.x.x

# 2. Update paket server
apt update && apt upgrade -y

# 3. Install Docker & Docker Compose
apt install -y docker.io docker-compose git curl nginx certbot python3-certbot-nginx
systemctl enable --now docker
systemctl enable --now nginx
```

---

### Langkah 1.2: Arahkan Domain (DNS Management)
Buka panel domain tempat Anda membeli domain, lalu buat **A Record**:
* **Host / Name:** `api` (atau subdomain yang diinginkan, misal `api.prakira.id`)
* **Type:** `A`
* **Target / IP Value:** Alamat IP VPS Anda (`103.150.x.x`)
* **TTL:** Automatic / 300 detik.

---

### Langkah 1.3: Deploy Basis Kode PRAKIRA di VPS

```bash
# 1. Pindah ke direktori /var/www/
mkdir -p /var/www/prakira && cd /var/www/prakira

# 2. Clone repository PRAKIRA
git clone https://github.com/USERNAME/PRAKIRA.git .

# 3. Pindah ke folder backend
cd backend

# 4. Buat file konfigurasi produksi .env
cp .env.example .env
nano .env
```

Sesuaikan isi file `.env` di VPS:
```ini
APP__ENVIRONMENT=production
APP__DEBUG=false

API__PREFIX=/api/v1
API__PORT=8000

# Database terhubung ke container postgres di docker-compose
DATABASE__URI=postgresql+asyncpg://prakira:PasswordKuatDatabase123!@db:5432/prakira_db
POSTGRES_USER=prakira
POSTGRES_PASSWORD=PasswordKuatDatabase123!
POSTGRES_DB=prakira_db

# Security & CORS (Izinkan akses dari mobile)
SECURITY__CORS_ORIGINS=["*"]

# JWT Key (Generate string acak yang panjang)
JWT__SECRET_KEY=kunci_rahasia_sangat_aman_dan_acak_produksi_prakira_2026
JWT__ALGORITHM=HS256
JWT__ACCESS_TOKEN_EXPIRE_MINUTES=60
JWT__REFRESH_TOKEN_EXPIRE_DAYS=30

# Firebase FCM (Notifikasi Push)
FIREBASE__ENABLED=true
FIREBASE__CREDENTIALS_PATH=/app/firebase-adminsdk.json
```

---

### Langkah 1.4: Menjalankan Container Backend via Docker Compose

```bash
# Jalankan database PostgreSQL dan FastAPI container di latar belakang
docker-compose up -d --build

# Jalankan migrasi database tabel (Alembic)
docker exec -it prakira_backend alembic upgrade head

# Periksa status kontainer
docker ps
```

---

### Langkah 1.5: Konfigurasi Nginx Reverse Proxy & SSL Gratis (HTTPS)
Buat konfigurasi virtual host di Nginx:

```bash
nano /etc/nginx/sites-available/prakira-api
```

Tempelkan konfigurasi berikut (ganti `api.prakira.id` dengan domain Anda):
```nginx
server {
    server_name api.prakira.id;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

Aktifkan dan pasang sertifikat SSL gratis dari Let's Encrypt:
```bash
ln -s /etc/nginx/sites-available/prakira-api /etc/nginx/sites-enabled/
nginx -t
systemctl reload nginx

# Pasang SSL Otomatis
certbot --nginx -d api.prakira.id
```

Sekarang backend Anda aktif di: `https://api.prakira.id/api/v1/health`

---

### Langkah 1.6: Perbarui Konfigurasi URL di Flutter Mobile
Buka file [mobile/lib/app/config/app_config.dart](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/app/config/app_config.dart):
```dart
case 'production':
  apiBaseUrl = 'https://api.prakira.id';
  break;
```
Ketika di-build rilis, aplikasi otomatis menembak server online tersebut!

---

## BAGIAN 2: MEMBUAT RELEASE SIGNING KEY (KEY.JKS) & KONFIGURASI GRADLE

Google Play Store **menolak** APK/Bundle yang ditandatangani dengan `debug.keystore`. Anda wajib membuat kunci sertifikat rilis pribadi (*Keystore*).

### Langkah 2.1: Buat Keystore Produksi dengan Keytool
Jalankan perintah ini di terminal laptop Anda:

```bash
keytool -genkey -v -keystore ~/prakira-release.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias prakira-release-key
```

*Terminal akan meminta beberapa input:*
1. **Enter keystore password:** *(Masukkan password rahasia, simpan baik-baik!)*
2. **What is your first and last name?:** PRAKIRA Indonesia
3. **What is the name of your organizational unit?:** Technology
4. **What is the name of your organization?:** PRAKIRA
5. **What is the name of your City or Locality?:** Jakarta
6. **What is the name of your State or Province?:** DKI Jakarta
7. **What is the two-letter country code?:** ID
8. Ketik `yes` saat konfirmasi.

> [!CAUTION]
> **SIMPAN FILE `~/prakira-release.jks` DAN PASSWORD-NYA DI TEMPAT AMAN (BACKUP KE CLOUD PRIBADI).**
> Jika file ini hilang, Anda tidak akan pernah bisa mengupdate aplikasi PRAKIRA di Play Store selamanya!

---

### Langkah 2.2: Pindahkan Keystore ke Proyek Mobile
Pindahkan file keystore ke folder Android:
```bash
cp ~/prakira-release.jks "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile/android/app/prakira-release.jks"
```

---

### Langkah 2.3: Buat File `android/key.properties`
Buat file baru di `mobile/android/key.properties` (file ini otomatis diabaikan oleh `.gitignore` sehingga password Anda tidak akan bocor ke GitHub):

```properties
storePassword=PASSWORD_KEYSTORE_ANDA
keyPassword=PASSWORD_KEYSTORE_ANDA
keyAlias=prakira-release-key
storeFile=prakira-release.jks
```

---

### Langkah 2.4: Konfigurasi `build.gradle.kts`
Edit file [mobile/android/app/build.gradle.kts](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/android/app/build.gradle.kts) untuk membaca `key.properties`:

```kotlin
import java.io.FileInputStream
import java.util.Properties

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    ...
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}
```

---

### Langkah 2.5: Build Android App Bundle (.aab) untuk Play Store
Google Play Store sekarang mewajibkan format **AAB** (bukan APK):

```bash
cd "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/mobile"
flutter build appbundle --release --dart-define=ENV=production
```

File rilis yang siap diunggah ke Google Play Console akan berada di:
`mobile/build/app/outputs/bundle/release/app-release.aab`

---

## BAGIAN 3: PENDAFTARAN AKUN GOOGLE PLAY CONSOLE DEVELOPER ($25)

### Langkah 3.1: Registrasi Akun
1. Kunjungi [Google Play Console](https://play.google.com/console/signup).
2. Login menggunakan Akun Google Anda.
3. Pilih tipe akun: **Personal** (Individu) atau **Organization** (Organisasi).
4. Lengkapi formulir profil pengembang:
   * Nama Pengembang Publik (contoh: *PRAKIRA Dev*).
   * Alamat email kontak yang aktif.
   * Nomor telepon (dengan kode `+62`).
5. Bayar biaya pendaftaran **$25 USD (sekali bayar seumur hidup)** menggunakan Kartu Debit/Kredit (Jenius, Jago, BCA Mastercard, Mandiri Visa, dsb. yang mendukung transaksi online internasional).
6. Lakukan Verifikasi Identitas: Google akan meminta foto **KTP** atau **SIM** asli pemilik akun untuk validasi identitas (proses verifikasi biasanya memakan waktu beberapa jam hingga 2 hari kerja).

---

### Langkah 3.2: Hubungkan Play App Signing ke Firebase Console *(Wajib untuk Google SSO!)*
Setelah membuat aplikasi baru di Play Console:
1. Masuk ke aplikasi di Play Console -> Buka menu **Setup** -> **App Integrity**.
2. Di tab **Play App Signing**, Anda akan melihat **SHA-1 certificate fingerprint**.
3. Buka [Firebase Console](https://console.firebase.google.com/) -> Masuk ke project `prakira-ae04c`.
4. Masuk ke **Project Settings** -> **Your Apps** -> Pilih `com.prakira.app`.
5. Klik **Add fingerprint** -> Masukkan nilai SHA-1 dari Play App Signing tersebut.
> *Dengan langkah ini, login Google SSO akan berfungsi 100% mulus saat didownload pengguna dari Play Store!*

---

## BAGIAN 4: HALAMAN KEBIJAKAN PRIVASI (PRIVACY POLICY)

Google Play Store mewajibkan tautan Kebijakan Privasi karena aplikasi PRAKIRA mengakses:
1. **Lokasi Pengguna (`ACCESS_FINE_LOCATION`)**: Digunakan untuk menampilkan titik risiko banjir terdekat di sekitar pengguna pada peta.
2. **Notifikasi Push (`POST_NOTIFICATIONS`)**: Digunakan untuk mengirimkan sinyal peringatan dini (Siaga 1, 2, 3) pos hidrologi sungai.
3. **Akun Pengguna & Google SSO**: Digunakan untuk manajemen sesi akun pengguna.

### Template Lengkap Kebijakan Privasi PRAKIRA

Simpan teks di bawah ini sebagai halaman web statis:

```markdown
# Kebijakan Privasi Aplikasi PRAKIRA

Terakhir diperbarui: 27 Oktober 2026

Selamat datang di PRAKIRA ("kami", "aplikasi"). Kami berkomitmen untuk melindungi privasi Anda. Kebijakan Privasi ini menjelaskan bagaimana data dan informasi pribadi Anda dikumpulkan, digunakan, dan dilindungi saat menggunakan aplikasi PRAKIRA.

### 1. Informasi yang Kami Kumpulkan
- **Data Lokasi (Geolocation):** Aplikasi mengumpulkan data lokasi perangkat Anda secara real-time saat aplikasi digunakan untuk menentukan status ketinggian air sungai dan risiko banjir di sekitar Anda. Data lokasi Anda tidak dijual kepada pihak ketiga.
- **Informasi Akun:** Nama, alamat email, dan identitas autentikasi saat Anda mendaftar atau masuk menggunakan Google Sign-In.
- **Data Perangkat & Telemetri:** Token perangkat Firebase Cloud Messaging (FCM) untuk pengiriman notifikasi darurat kebencanaan.

### 2. Penggunaan Informasi
Informasi yang kami kumpulkan digunakan semata-mata untuk:
- Memberikan prediksi risiko multi-bencana (banjir, cuaca ekstrem, kualitas udara) secara akurat.
- Mengirimkan sinyal peringatan dini dan evakuasi otomatis.
- Menjaga keandalan serta keamanan sistem peringatan dini.

### 3. Keamanan Data
Data pribadi Anda dilindungi menggunakan enkripsi standar industri (HTTPS/TLS) saat transit dan disimpan pada basis data yang terproteksi.

### 4. Hak Pengguna
Anda berhak untuk meminta penghapusan akun atau penarikan izin akses lokasi kapan saja melalui pengaturan sistem perangkat Anda atau menghubungi tim kami di `support@prakira.id`.

### 5. Kontak
Jika Anda memiliki pertanyaan mengenai Kebijakan Privasi ini, silakan hubungi kami melalui email: `support@prakira.id`.
```

### Cara Hosting Kebijakan Privasi Gratis (0 Rupiah):
* **Pilihan 1: GitHub Pages:**
  Buat repository publik `prakira-privacy`, simpan teks di atas sebagai `index.html` atau `index.md`, lalu aktifkan GitHub Pages di menu Settings. URL Anda: `https://USERNAME.github.io/prakira-privacy/`.
* **Pilihan 2: Notion / Google Docs:**
  Buka Google Docs, tempelkan teks di atas, lalu klik *File -> Share -> Publish to web*. Gunakan tautan publik tersebut di Play Console.

---

## BAGIAN 5: ASET GRAFIS & COPYWRITING PLAY STORE LISTING

Berikut adalah spesifikasi aset dan teks yang perlu disiapkan sebelum mengisi halaman formulir Play Store:

### 5.1 Spesifikasi Dimensi Grafis
| Jenis Aset | Dimensi / Resolusi | Format | Catatan Penting |
|---|---|---|---|
| **App Icon** | `512 x 512 px` | PNG 32-bit (maks 1MB) | Ikon logo PRAKIRA (tetesan air biru). |
| **Feature Graphic** | `1024 x 500 px` | JPEG atau PNG (maks 15MB) | Banner utama di bagian atas Play Store. Hindari teks terlalu mepet pinggir. |
| **Tangkapan Layar HP** | Min 2, Maks 8 gambar | PNG / JPEG (1080 x 1920 atau 1080 x 2400 px) | Screenshot: (1) Dashboard Utama, (2) Peta Monitoring Pos Sungai, (3) Peringatan Dini Bencana. |

---

### 5.2 Naskah Copywriting Play Store (Siap Salin)

#### Judul Aplikasi (App Title - Maks 30 Karakter)
```text
PRAKIRA: Pantau Banjir & Cuaca
```

#### Deskripsi Singkat (Short Description - Maks 80 Karakter)
```text
Sistem peringatan dini banjir, telemetri pos sungai & cuaca akurat berbasis AI.
```

#### Deskripsi Lengkap (Full Description - Maks 4000 Karakter)
```text
PRAKIRA adalah sistem pemantauan dan peringatan dini bencana cerdas yang dirancang untuk melindungi keselamatan Anda dan keluarga dari ancaman banjir serta kondisi cuaca ekstrem.

Mengintegrasikan data pengamatan cuaca resmi, pos hidrologi pintu air utama (Katulampa, Depok, Manggarai, dsb.), serta model Machine Learning mutakhir, PRAKIRA menyajikan prakiraan risiko yang cepat, presisi, dan real-time.

FITUR UTAMA:
• Pemantauan Pos Duga Air Real-Time: Pantau status tinggi muka air sungai dari hulu hingga hilir secara transparan dan akurat.
• Prediksi Risiko Multi-Bencana AI: Analisis cerdas risiko banjir, angin kencang, dan kualitas udara di wilayah tempat tinggal Anda.
• Peringatan Dini Kilat: Dapatkan notifikasi darurat langsung di ponsel Anda saat status sungai meningkat ke level Siaga.
• Peta Risiko Interaktif: Visualisasi kondisi cuaca dan hidrologi di berbagai zona pemukiman.
• Dukungan Sensor Komunitas (IoT): Integrasi telemetri sensor mandiri untuk pemantauan genangan tingkat lingkungan lokal.

Kesiapsiagaan dimulai dari informasi yang akurat. Pasang PRAKIRA sekarang dan amankan lingkungan Anda dari risiko banjir!
```

---

## RINGKASAN URUTAN EKSEKUSI

```
1. Buat Key.jks & Konfigurasi Gradle   ──► (File app-release.aab siap)
2. Buka Akun Play Console & Bayar $25   ──► (Verifikasi identitas KTP/SIM)
3. Upload Privacy Policy Gratis         ──► (Link GitHub Pages/Google Doc)
4. Deploy Backend ke VPS Online         ──► (HTTPS https://api.prakira.id aktif)
5. Masukkan SHA-1 Play Store ke Firebase ──► (SSO Google siap 100%)
6. Submit Review di Play Console        ──► (Menunggu persetujuan rilis publik Google ~3-5 hari)
```
