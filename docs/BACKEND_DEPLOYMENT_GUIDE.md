# PANDUAN DETAIL DEPLOYMENT BACKEND PRAKIRA KE SERVER ONLINE (VPS)

Dokumen ini adalah panduan langkah-demi-langkah mendalam dan praktis untuk pemula (*step-by-step guide*) untuk memindahkan backend **PRAKIRA** (FastAPI + PostgreSQL + Machine Learning Multi-Bencana) dari komputer lokal ke server online publik (VPS) menggunakan **Docker & Nginx HTTPS**, agar dapat diakses 24 jam nonstop oleh aplikasi Android di seluruh dunia.

---

## DAFTAR LANGKAH
1. [Langkah 1: Memilih & Menyewa Server VPS](#langkah-1-memilih--menyewa-server-vps)
2. [Langkah 2: Menghubungkan Domain ke Alamat IP VPS (DNS Record)](#langkah-2-menghubungkan-domain-ke-alamat-ip-vps-dns-record)
3. [Langkah 3: Login SSH & Instalasi Perangkat Lunak Server](#langkah-3-login-ssh--instalasi-perangkat-lunak-server)
4. [Langkah 4: Menyiapkan Kode PRAKIRA di Server](#langkah-4-menyiapkan-kode-prakira-di-server)
5. [Langkah 5: Konfigurasi File Lingkungan (.env) Produksi](#langkah-5-konfigurasi-file-lingkungan-env-produksi)
6. [Langkah 6: Menjalankan Backend & Database via Docker Compose](#langkah-6-menjalankan-backend--database-via-docker-compose)
7. [Langkah 7: Migrasi Database & Injeksi Data Wilayah (Seeding)](#langkah-7-migrasi-database--injeksi-data-wilayah-seeding)
8. [Langkah 8: Setup Domain & Sertifikat SSL HTTPS Gratis (Certbot)](#langkah-8-setup-domain--sertifikat-ssl-https-gratis-certbot)
9. [Langkah 9: Mengarahkan Aplikasi Mobile Flutter ke Server Baru](#langkah-9-mengarahkan-aplikasi-mobile-flutter-ke-server-baru)
10. [Langkah 10: Pemeliharaan, Backup Otomatis & Pemantauan](#langkah-10-pemeliharaan-backup-otomatis--pemantauan)

---

## LANGKAH 1: MEMILIH & MENYEWA SERVER VPS

### 1.1 Spesifikasi Server yang Direkomendasikan
Backend PRAKIRA sangat efisien karena menggunakan arsitektur asinkron dan local in-memory caching.
* **CPU:** 1 vCPU (atau 2 vCPU lebih baik).
* **RAM:** 2 GB RAM (Minimal 1 GB + Swap, disarankan 2 GB agar PostgreSQL & ML lancar).
* **Penyimpanan:** 25 GB SSD / NVMe.
* **Sistem Operasi:** **Ubuntu 22.04 LTS** atau **Ubuntu 24.04 LTS** (64-bit).

### 1.2 Pilihan Penyedia VPS (Budget Friendly)
| Penyedia VPS | Lokasi Server | Estimasi Harga / Bulan | Metode Pembayaran |
|---|---|---|---|
| **IDCloudHost** | Jakarta, Indonesia | Rp 50.000 – Rp 80.000 | QRIS, Transfer Bank, GoPay |
| **Niagahoster / DomaiNesia** | Jakarta, Indonesia | Rp 60.000 – Rp 100.000 | Virtual Account, E-Wallet |
| **DigitalOcean** | Singapura | $4 – $6 (~Rp 70.000) | Kartu Debit / Jenius / PayPal |
| **Hetzner Cloud** | Jerman / Finlandia | €3.5 (~Rp 60.000) | Kartu Debit / Kredit |

> [!TIP]
> Untuk pengguna di Indonesia, disarankan memilih lokasi server **Jakarta** atau **Singapura** agar latensi pengiriman notifikasi peringatan banjir ke ponsel pengguna sangat cepat (< 20 ms).

Setelah memesan, Anda akan mendapatkan email berisi:
* **Alamat IP Publik VPS** (contoh: `103.150.90.12`).
* **Username:** `root`
* **Password awal** (atau SSH Key).

---

## LANGKAH 2: MENGHUBUNGKAN DOMAIN KE ALAMAT IP VPS (DNS RECORD)

Agar backend Anda memiliki alamat resmi yang aman dan ber-SSL (contoh: `https://api.prakira.id`), Anda memerlukan domain:

1. Beli domain di penyedia domain mana saja (contoh: `prakira.id`, `prakira.my.id` sekitar Rp 15.000/tahun).
2. Masuk ke menu **DNS Management** di panel domain Anda.
3. Tambahkan satu baris **A Record** baru:
   * **Host / Subdomain:** `api`
   * **Type:** `A`
   * **Target / Nilai IP:** Masukkan alamat IP VPS Anda (misal: `103.150.90.12`).
   * **TTL:** `300` detik atau `Automatic`.
4. Simpan. *(Catatan: Propagasi DNS biasanya membutuhkan waktu 5–15 menit)*.

---

## LANGKAH 3: LOGIN SSH & INSTALASI PERANGKAT LUNAK SERVER

Buka Terminal di laptop Mac Anda, lalu hubungkan ke VPS:

```bash
# Ganti dengan IP VPS Anda yang sebenarnya
ssh root@103.150.90.12
```

Setelah berhasil masuk ke server Ubuntu, jalankan perintah-perintah berikut:

### 3.1 Update Sistem Operasi & Pasang Paket Dasar
```bash
apt update && apt upgrade -y
apt install -y git curl wget ufw htop nano ca-certificates gnupg
```

### 3.2 Pasang Docker & Docker Compose (Versi Resmi Terbaru)
```bash
# Pasang GPG key resmi Docker
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

# Tambahkan repository Docker
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker engine & plugin compose
apt update
apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Aktifkan layanan Docker
systemctl enable --now docker
docker --version
docker compose version
```

### 3.3 Pasang Web Server Nginx & Certbot (Untuk HTTPS)
```bash
apt install -y nginx certbot python3-certbot-nginx
systemctl enable --now nginx
```

### 3.4 Amankan Firewall Server (UFW)
```bash
ufw default deny incoming
ufw default allow outgoing
ufw allow ssh         # Port 22
ufw allow http        # Port 80
ufw allow https       # Port 443
ufw --force enable
ufw status
```

---

## LANGKAH 4: MENYIAPKAN KODE PRAKIRA DI SERVER

### 4.1 Clone Repository ke Direktori `/var/www/`
```bash
mkdir -p /var/www/prakira
cd /var/www/prakira

# Clone repository PRAKIRA dari GitHub
git clone https://github.com/USERNAME_ANDA/PRAKIRA.git .
```

### 4.2 Pastikan File Artefak AI Model Tersedia
Pindah ke direktori backend:
```bash
cd /var/www/prakira/backend
ls -lh models/
```
*Pastikan file `multi_disaster_model.pkl` (~460 KB) ada di dalam folder `models/`*. Jika belum ada, Anda bisa menyalinnya dari laptop menggunakan perintah SCP dari laptop Anda:
```bash
# Jalankan di terminal LAPTOP (bukan di server):
scp "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend/models/multi_disaster_model.pkl" root@103.150.90.12:/var/www/prakira/backend/models/
```

---

## LANGKAH 5: KONFIGURASI FILE LINGKUNGAN (.ENV) PRODUKSI

Di dalam folder `/var/www/prakira/backend`:

```bash
cp .env.example .env
nano .env
```

Ubah isinya sesuai konfigurasi produksi yang aman:

```ini
# ==========================================
# APP SETTINGS
# ==========================================
APP__ENVIRONMENT=production
APP__DEBUG=false

# ==========================================
# API SETTINGS
# ==========================================
API__PREFIX=/api/v1
API__PORT=8000

# ==========================================
# DATABASE SETTINGS
# ==========================================
POSTGRES_USER=prakira
# GANTI DENGAN PASSWORD KUAT ANDA SENDIRI:
POSTGRES_PASSWORD=PrakiraProduksiSangatKuat_2026!
POSTGRES_DB=prakira_db
DATABASE__URI=postgresql+asyncpg://prakira:PrakiraProduksiSangatKuat_2026!@db:5432/prakira_db

# ==========================================
# SECURITY & CORS
# ==========================================
# Boleh menggunakan ["*"] untuk melayani request mobile app dari mana saja
SECURITY__CORS_ORIGINS=["*"]

# ==========================================
# JWT AUTHENTICATION
# ==========================================
# Buat string acak unik dan panjang untuk keamanan token JWT
JWT__SECRET_KEY=9f8e7d6c5b4a31200192837465aabbccddeeff11223344556677889900aabbcc
JWT__ALGORITHM=HS256
JWT__ACCESS_TOKEN_EXPIRE_MINUTES=60
JWT__REFRESH_TOKEN_EXPIRE_DAYS=30

# ==========================================
# LOGGING & SCHEDULER
# ==========================================
LOGGING__LEVEL=INFO
SCHEDULER__INTERVAL_SECONDS=3600

# ==========================================
# FIREBASE FCM (Push Notifications)
# ==========================================
FIREBASE__ENABLED=true
FIREBASE__CREDENTIALS_PATH=/app/firebase-adminsdk.json
```

*Tekan `Ctrl + O` lalu `Enter` untuk menyimpan, kemudian `Ctrl + X` untuk keluar dari nano.*

---

## LANGKAH 6: MENJALANKAN BACKEND & DATABASE VIA DOCKER COMPOSE

Sistem PRAKIRA telah dikemas dalam konfigurasi `docker-compose.yml` yang otomatis menjalankan kontainer **PostgreSQL 16** dan kontainer **FastAPI Backend**.

Jalankan perintah ini di `/var/www/prakira/backend`:

```bash
docker compose up -d --build
```

Tunggu proses build selesai (~1-2 menit). Setelah selesai, periksa status kontainer:

```bash
docker compose ps
```

*Hasil yang diharapkan:*
```text
NAME                IMAGE                  COMMAND                  SERVICE   STATUS              PORTS
prakira_backend     backend-backend        "uvicorn app.main:ap…"   backend   running             0.0.0.0:8000->8000/tcp
prakira_postgres    postgres:16-alpine     "docker-entrypoint.s…"   db        running (healthy)   0.0.0.0:5432->5432/tcp
```

Anda dapat melihat log server secara langsung kapan saja dengan:
```bash
docker compose logs -f backend
```

---

## LANGKAH 7: MIGRASI DATABASE & INJEKSI DATA WILAYAH (SEEDING)

Sekarang kita buat tabel-tabel database di PostgreSQL dan isi wilayah pos pantau sungai resmi (Katulampa, Depok, Manggarai, Kelapa Gading, dll.):

### 7.1 Eksekusi Migrasi Database (Alembic)
```bash
docker compose exec backend alembic upgrade head
```
*Tabel-tabel `users`, `areas`, `alerts`, `device_tokens`, `flood_predictions`, dan `sensor_readings` akan otomatis terbuat di database PostgreSQL produksi.*

### 7.2 Injeksi Data Wilayah Pos Pantau Resmi Jabodetabek
```bash
docker compose exec backend python scripts/seed_real_jabodetabek_areas.py
```

### 7.3 Bootstrap Akun Admin (Opsional)
```bash
docker compose exec backend python scripts/bootstrap_admin.py
```

---

## LANGKAH 8: SETUP DOMAIN & SERTIFIKAT SSL HTTPS GRATIS (CERTBOT)

Saat ini backend berjalan di port internal `8000`. Kita gunakan Nginx sebagai reverse proxy agar dapat diakses melalui port web standar `80` (HTTP) dan `443` (HTTPS).

### 8.1 Buat Konfigurasi Virtual Host Nginx
```bash
nano /etc/nginx/sites-available/prakira-api
```

Tempelkan konfigurasi berikut *(Ganti `api.prakira.id` dengan subdomain Anda)*:

```nginx
server {
    listen 80;
    server_name api.prakira.id;

    client_max_body_size 20M;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # Timeout handling
        proxy_connect_timeout 60s;
        proxy_send_timeout 60s;
        proxy_read_timeout 60s;
    }
}
```

Simpan file (`Ctrl + O`, `Enter`, `Ctrl + X`).

### 8.2 Aktifkan Konfigurasi & Reload Nginx
```bash
ln -s /etc/nginx/sites-available/prakira-api /etc/nginx/sites-enabled/
nginx -t
systemctl reload nginx
```

### 8.3 Pasang Sertifikat SSL HTTPS Resmi dari Let's Encrypt (Gratis & Otomatis)
```bash
certbot --nginx -d api.prakira.id
```
*Certbot akan meminta alamat email Anda dan menyetujui syarat layanan. Pilih opsi redirect HTTP ke HTTPS otomatis (`Redirect`).*

### 8.4 Uji Coba Endpoint Online Anda
Buka browser di laptop atau HP Anda, dan kunjungi:
* `https://api.prakira.id/api/v1/health`
* `https://api.prakira.id/api/v1/data/weather?region_id=31.74.01`
* `https://api.prakira.id/api/v1/data/sensors?region_id=31.74.01`

*Jika muncul respon JSON status 200 OK yang rapi, berarti **Backend PRAKIRA Anda sudah 100% ONLINE dan Beroperasi Penuh!***

---

## LANGKAH 9: MENGARAHKAN APLIKASI MOBILE FLUTTER KE SERVER BARU

Sekarang, buka file konfigurasi Flutter di laptop Anda:
File: [mobile/lib/app/config/app_config.dart](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/mobile/lib/app/config/app_config.dart)

Pastikan bagian `case 'production':` mengarah ke domain baru Anda:
```dart
    switch (env) {
      case 'production':
        apiBaseUrl = 'https://api.prakira.id';
        break;
      case 'staging':
...
```

Sekarang ketika Anda menjalankan build rilis:
```bash
flutter build appbundle --release --dart-define=ENV=production
```
Aplikasi yang diinstal pengguna dari Play Store akan secara otomatis tersambung ke server online Anda, bukan ke laptop lokal lagi!

---

## LANGKAH 10: PEMELIHARAAN, BACKUP OTOMATIS & PEMANTAUAN

### 10.1 Cara Memperbarui Kode jika Ada Update Terbaru
Jika di kemudian hari ada fitur baru di GitHub:
```bash
cd /var/www/prakira
git pull origin main
cd backend
docker compose up -d --build
docker compose exec backend alembic upgrade head
```

### 10.2 Cara Otomatis Menghidupkan Server saat VPS Reboot
Konfigurasi `restart: unless-stopped` dan `restart: always` pada `docker-compose.yml` menjamin bahwa jika server mati lampu atau restart mendadak, kontainer backend dan database otomatis hidup kembali tanpa Anda perlu campur tangan manual.

### 10.3 Perintah Backup Database Manual Kapan Saja
```bash
docker compose exec -t db pg_dump -U prakira prakira_db > /root/backup_prakira_$(date +%F).sql
```
