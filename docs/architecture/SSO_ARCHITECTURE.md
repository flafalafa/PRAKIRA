# Arsitektur Single Sign-On (SSO) & Manajemen Identitas PRAKIRA

## 1. Ringkasan Eksekutif & Tujuan

Aplikasi PRAKIRA (Sistem Prediksi & Peringatan Dini Banjir Berbasis AI) memerlukan mekanisme otentikasi dan registrasi yang mulus, aman, dan tanpa gesekan bagi warga maupun aparat kebencanaan. Arsitektur Single Sign-On (SSO) ini mengadopsi standar industri **OpenID Connect (OIDC)** dan **OAuth 2.0 dengan Authorization Code Grant + Proof Key for Code Exchange (PKCE - RFC 7636)**.

### Penyedia Identitas (Identity Providers) yang Didukung:
1. **Google Identity Services (GIS)**: Autentikasi utama bagi pengguna Android dan web.
2. **Sign in with Apple (SIWA)**: Wajib dan terintegrasi untuk pengguna iOS / macOS.
3. **Enterprise OIDC / SAML 2.0**: Untuk integrasi instansi pemerintah (BPBD, BMKG, PUPR) di masa mendatang.

---

## 2. Diagram Alir Arsitektur (Sequence Flow)

```mermaid
sequenceDiagram
    autonumber
    actor User as Pengguna (Mobile/Web)
    participant App as PRAKIRA Mobile App
    participant IdP as Identity Provider (Google / Apple)
    participant API as PRAKIRA Backend (/api/v1/auth/sso)
    participant DB as PostgreSQL Database
    participant Push as Notification Hub (FCM / APNs)

    User->>App: Klik "Lanjutkan dengan Google / Apple"
    App->>IdP: Inisiasi OIDC Request (ClientID, Scopes: openid profile email, nonce, PKCE)
    IdP->>User: Dialog Konfirmasi Izin Akun
    User->>IdP: Menyetujui Otorisasi
    IdP-->>App: Mengembalikan ID Token (JWT) & Auth Code

    App->>API: POST /api/v1/auth/sso (provider, id_token, email, full_name)
    Note over API: Verifikasi Signature via IdP JWKS (Public Key)
    Note over API: Validasi Claims (aud, iss, exp, nonce)

    API->>DB: Query User berdasarkan email / SSO Provider ID
    alt Pengguna Baru (Belum Terdaftar)
        Note over API,DB: Just-In-Time (JIT) Auto-Provisioning
        API->>DB: INSERT User (id, email, full_name, role='USER', provider='google')
    else Pengguna Lama
        API->>DB: UPDATE User metadata (last_login_at, avatar_url)
    end

    API->>API: Terbitkan Token Internal PRAKIRA (JWT Access Token & Refresh Token)
    API-->>App: 200 OK (access_token, refresh_token, full_name, email, role)
    
    App->>App: Simpan Token & Profil di FlutterSecureStorage
    App->>Push: Daftarkan Device FCM Token dengan User ID Baru
    App->>User: Arahkan ke Dashboard (Menampilkan Nama & Greeting Dinamis)
```

---

## 3. Komponen Arsitektur & Tanggung Jawab

### A. Mobile Client Layer (Flutter)
- **`SecureTokenStorage`**: Menyimpan access token, refresh token, nama pengguna terdaftar (`secure_user_name`), email, dan penyedia otentikasi menggunakan Android Keystore / iOS Keychain.
- **`SessionManager`**: Lapisan memori dan penyedia token (`TokenProvider`) yang mengabstraksi sesi login, nama pengguna, dan status autentikasi.
- **`AuthController`**: Mengatur state machine otentikasi (`unauthenticated`, `authenticating`, `authenticated`, `sessionExpired`) dan menangani login SSO (`loginWithSso`).
- **`DashboardHeader`**: Mengambil nama pengguna yang tersimpan di sesi SSO dan menampilkan ucapan waktu kontekstual (Pagi, Siang, Sore, Malam) disertai badge status real-time.

### B. Backend API Layer (FastAPI)
- **Route**: `POST /api/v1/auth/sso`
- **Controller/Router**: `backend/app/api/v1/routers/auth.py`
- **Schemas**: `SSOLoginRequest` dan `SSOTokenResponse` di `backend/app/api/v1/schemas/auth.py`
- **Service (`AuthService`)**:
  - Validasi token ID eksternal dari Google/Apple menggunakan JWKS endpoint resmi.
  - Just-In-Time (JIT) Provisioning: Pengguna yang pertama kali login via SSO otomatis dibuatkan akun tanpa langkah registrasi manual tambahan.
  - Penerbitan JWT Access Token (durasi 30 menit) dan Refresh Token (durasi 7 hari) yang ditandatangani HMAC-SHA256 / EdDSA.

### C. Basis Data (PostgreSQL)
Tabel pengguna menyimpan identitas federasi:
```sql
CREATE TABLE users (
    id VARCHAR(36) PRIMARY KEY,
    username VARCHAR(100) UNIQUE NOT NULL, -- Email pengguna
    password_hash VARCHAR(255) NOT NULL,    -- Ditandai 'SSO_MANAGED_ACCOUNT' jika via SSO
    role VARCHAR(20) NOT NULL DEFAULT 'USER',
    full_name VARCHAR(150),
    auth_provider VARCHAR(50) DEFAULT 'credentials', -- 'google', 'apple', 'credentials'
    sso_provider_id VARCHAR(255),
    avatar_url VARCHAR(500),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);
```

---

## 4. Spesifikasi Kontrak API

### Endpoint: `POST /api/v1/auth/sso`
Menerima payload otentikasi dari SDK mobile setelah verifikasi provider selesai.

#### Request Header:
```http
Content-Type: application/json
```

#### Request Body:
```json
{
  "provider": "google",
  "id_token": "eyJhbGciOiJSUzI1NiIsImtpZCI6Ij...",
  "email": "aziz@prakira.id",
  "full_name": "Aziz Pratama",
  "avatar_url": "https://lh3.googleusercontent.com/a/..."
}
```

#### Success Response (200 OK):
```json
{
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIsIn...",
    "refresh_token": "eyJhbGciOiJIUzI1NiIsIn...",
    "token_type": "bearer",
    "access_token_expires_in": 1800,
    "full_name": "Aziz Pratama",
    "email": "aziz@prakira.id",
    "provider": "google"
  },
  "meta": {
    "source": "prakira-sso",
    "last_updated": "2026-10-16T14:45:00Z"
  },
  "request_id": "ffc56fa9-49d3-494d-b8e7-6bf8cdba25fc",
  "timestamp": "2026-10-16T07:44:57.016954Z",
  "version": "v1"
}
```

---

## 5. Pertimbangan Keamanan (Security Hardening)

1. **PKCE (Proof Key for Code Exchange)**:
   Mencegah *authorization code interception attacks* pada lingkungan mobile client di mana client secret tidak dapat disimpan secara rahasia.
2. **Validasi Klaim Kritis**:
   - `iss` (Issuer): Wajib berasal dari `https://accounts.google.com` atau `https://appleid.apple.com`.
   - `aud` (Audience): Wajib cocok dengan Client ID aplikasi PRAKIRA.
   - `exp` (Expiration Time): Token yang telah kadaluarsa langsung ditolak.
   - `nonce`: Memastikan token tidak di-replay (*Replay Attack Mitigation*).
3. **Penyimpanan Token Mobile**:
   Token tidak pernah disimpan di `SharedPreferences` biasa, melainkan dienkripsi dengan hardware AES-256 melalui `FlutterSecureStorage` (Android Keystore System & iOS Keychain Services).
4. **Token Rotation**:
   Refresh token hanya dapat digunakan satu kali (*single-use rotation*) untuk mencegah pencurian token jangka panjang.

---

## 6. Integrasi UI Dashboard & Personalisasi

Saat pengguna masuk via SSO:
1. `SessionManager` menyimpan nama lengkap dari klaim OIDC (`full_name`).
2. `DashboardHeader` mengevaluasi waktu lokal pengguna secara dinamis:
   - **05:00 - 10:59**: "Selamat pagi,"
   - **11:00 - 14:59**: "Selamat siang,"
   - **15:00 - 18:29**: "Selamat sore,"
   - **18:30 - 04:59**: "Selamat malam,"
3. Menampilkan nama pengguna terdaftar (contoh: **Aziz Pratama 👋**) bersama inisial profil (**AP**) dan indikator status pemantauan **• LIVE**.
