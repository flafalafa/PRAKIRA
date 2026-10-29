# PANDUAN LENGKAP PENGGUNAAN SUPABASE POSTGRESQL (100% GRATIS) UNTUK PRAKIRA

Dokumen ini menjelaskan panduan langkah-demi-langkah praktis untuk pemula (*step-by-step*) untuk menyiapkan dan menghubungkan basis data cloud **Supabase Free Tier (PostgreSQL)** ke backend **PRAKIRA**, tanpa memerlukan kartu kredit dan 100% gratis selamanya.

---

## MENGAPA SUPABASE FREE TIER COCOK UNTUK PRAKIRA?

| Fitur | Supabase Free Tier | Keterangan untuk PRAKIRA |
|---|---|---|
| **Biaya** | **Rp 0 (Gratis)** | Tidak butuh kartu kredit saat mendaftar. |
| **Kapasitas Database** | **500 MB** | Lebih dari cukup untuk menampung > 50.000 akun dan jutaan log sensor. |
| **Batas Waktu Komputasi** | **Tidak Dibatasi Jam (Tanpa 100 CU-hrs limit)** | Berbeda dengan Neon, Supabase tidak membatasi jam komputasi aktif. |
| **Lokasi Server** | **Singapura (ap-southeast-1)** | Jarak terdekat ke Indonesia (latensi kilat < 15 ms). |
| **Dashboard UI** | **Table Editor & SQL Web** | Anda bisa melihat, mengedit, dan mengecek isi database langsung dari browser seperti spreadsheet Excel! |

---

## LANGKAH 1: DAFTAR & BUAT PROYEK DI SUPABASE (2 MENIT)

1. Buka situs resmi Supabase: [https://supabase.com](https://supabase.com)
2. Klik tombol hijau **Start your project** (atau **Sign in**).
3. Pilih **Continue with GitHub** (masuk menggunakan akun GitHub Anda).
4. Di halaman dashboard organisasi Anda, klik **New Project**.
5. Isi formulir pembuatan database:
   * **Name:** `prakira-db`
   * **Database Password:** Buat password yang kuat, misal: `PrakiraDbKuat2026!#` *(PENTING: Simpan password ini di catatan Anda!)*
   * **Region:** Pilih **Singapore (ap-southeast-1)** *(Wajib Singapura agar akses dari Indonesia super cepat!)*
   * **Pricing Plan:** Pilih **Free ($0/month)**.
6. Klik tombol **Create new project**.
7. Tunggu sekitar 1–2 menit hingga status berubah dari *Setting up project* menjadi hijau (*Active*).

---

## LANGKAH 2: MENGAMBIL CONNECTION STRING SUPABASE

Setelah proyek aktif:

1. Di menu sidebar kiri paling bawah, klik ikon ⚙️ (**Project Settings**).
2. Di bagian navigasi pengaturan, pilih menu **Database**.
3. Gulir ke bawah ke bagian **Connection string**.
4. Di tab **URI**, Anda akan melihat dua mode:
   * **Mode Session Pooler (Direkomendasikan - Port 5432):**
     ```text
     postgresql://postgres.[PROJECT-REF]:[YOUR-PASSWORD]@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres
     ```
   * *(Keterangan: Ganti `[YOUR-PASSWORD]` dengan password yang Anda buat di Langkah 1 tadi)*.

---

## LANGKAH 3: FORMAT CONNECTION STRING UNTUK PRAKIRA (FASTAPI ASYNCPG)

FastAPI PRAKIRA menggunakan driver asinkron berkecepatan tinggi `asyncpg`. Anda cukup menambahkan `+asyncpg` setelah kata `postgresql`:

### Contoh Format URL:
```text
postgresql+asyncpg://postgres.abcdefghijklmnop:PrakiraDbKuat2026!#@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres
```

---

## LANGKAH 4: PASANG DI FILE `.ENV` BACKEND PRAKIRA

Buka file konfigurasi backend Anda di laptop:
File: [backend/.env](file:///Users/aziz/Documents/[2]%20Work%20SH/[4]%20PRAKIRA/PRAKIRA/backend/.env)

Cari variabel `DATABASE__URI` dan ganti nilainya dengan string koneksi Supabase Anda:

```ini
# Ganti dengan URI Supabase Anda:
DATABASE__URI=postgresql+asyncpg://postgres.abcdefghijklmnop:PrakiraDbKuat2026!#@aws-0-ap-southeast-1.pooler.supabase.com:5432/postgres
```

---

## LANGKAH 5: JALANKAN MIGRASI TABEL OTOMATIS (ALEMBIC)

Sekarang, dari terminal laptop Anda, buat seluruh tabel PRAKIRA di database cloud Supabase secara otomatis:

```bash
# 1. Pindah ke folder backend
cd "/Users/aziz/Documents/[2] Work SH/[4] PRAKIRA/PRAKIRA/backend"

# 2. Jalankan migrasi database
uv run alembic upgrade head
```

*Output yang diharapkan:*
```text
INFO  [alembic.runtime.migration] Context impl PostgresqlImpl.
INFO  [alembic.runtime.migration] Will assume transactional DDL.
INFO  [alembic.runtime.migration] Running upgrade  -> 20260901_1045, add users table
INFO  [alembic.runtime.migration] Running upgrade 20260901_1045 -> 20260901_1241, create alerts table
INFO  [alembic.runtime.migration] Running upgrade 20260901_1241 -> 20260901_1410, create device tokens table
INFO  [alembic.runtime.migration] Running upgrade 20260901_1410 -> 20261016_1600, update users table
INFO  [alembic.runtime.migration] Running upgrade 20261016_1600 -> 20261022_1200, add scheduler state
```

---

## LANGKAH 6: INJEKSI DATA RESMI WILAYAH & POS PANTAU SUNGAI (SEEDING)

Setelah tabel terbuat di Supabase, masukkan data pos hidrologi resmi (Katulampa, Depok, Manggarai, Kelapa Gading, dsb.):

```bash
# Jalankan skrip seed wilayah Jabodetabek ke Supabase
uv run python scripts/seed_real_jabodetabek_areas.py
```

*Output yang diharapkan:*
```text
Seeding 14 flood-prone Jabodetabek areas into database...
Successfully inserted area: area-1 (Jakarta Pusat)
Successfully inserted area: area-2 (Jakarta Selatan)
Successfully inserted area: area-3 (Bendung Katulampa)
...
All official areas successfully seeded!
```

---

## LANGKAH 7: VERIFIKASI LANGSUNG DI DASHBOARD SUPABASE

1. Buka kembali dashboard proyek Anda di [https://supabase.com/dashboard](https://supabase.com/dashboard).
2. Klik menu **Table Editor** (ikon tabel di menu kiri).
3. Anda akan melihat seluruh tabel PRAKIRA sudah muncul lengkap dengan datanya:
   * Tabel `areas` (berisi pos Katulampa, Manggarai, dll.).
   * Tabel `users`
   * Tabel `alerts`
   * Tabel `flood_predictions`
   * Tabel `device_tokens`

---

## LANGKAH 8: JALANKAN BACKEND ANDA DENGAN SUPABASE

Jalankan backend FastAPI Anda di laptop atau di cloud:
```bash
uv run uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Kini backend PRAKIRA Anda sudah tersambung langsung ke cloud database Supabase!

### Tips Tambahan (Supabase Free Inactivity Policy):
Supabase memiliki kebijakan: jika database **sama sekali tidak disentuh kueri selama 7 hari berturut-turut**, database akan dijeda (*paused*).
* Namun, karena backend PRAKIRA aktif memantau data cuaca dan pos sungai, database Anda akan tetap aktif.
* Jika suatu saat Anda libur panjang dan database dijeda, Anda cukup membuka dashboard Supabase dan klik tombol **"Restore Project"** (dalam 30 detik database aktif kembali dengan semua data utuh tanpa hilang).
