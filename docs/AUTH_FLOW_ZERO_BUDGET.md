# Alur Autentikasi Zero-Budget (AUTH_FLOW_ZERO_BUDGET)

Versi: 1.0  
Proyek: PRAKIRA  
Status: Spesifikasi Desain  

---

## 0. Prinsip: Zero Budget

Semua solusi di bawah ini **100% gratis**, tanpa biaya third-party:

| Kebutuhan | Solusi Gratis | Biaya |
|---|---|---|
| Google SSO | `google_sign_in` Flutter package + Google OAuth2 | Rp 0 |
| Apple SSO | `sign_in_with_apple` Flutter package | Rp 0 |
| Email registrasi | Email/password + bcrypt (sudah ada) | Rp 0 |
| Verifikasi email | Gmail SMTP (app password) atau Resend free tier | Rp 0 |
| Password reset | Email link via SMTP | Rp 0 |
| JWT tokens | PyJWT (sudah ada) | Rp 0 |
| Password hashing | bcrypt via passlib (sudah ada) | Rp 0 |

---

## 1. Arsitektur Autentikasi

```
┌─────────────────────────────────────────────────────────────┐
│                    MOBILE APP (Flutter)                      │
│                                                              │
│  ┌──────────┐   ┌──────────┐   ┌──────────┐                │
│  │  Login   │   │ Register │   │ Verify   │                │
│  │  Screen  │   │  Screen  │   │  Email   │                │
│  └────┬─────┘   └────┬─────┘   └────┬─────┘                │
│       │               │              │                       │
│  ┌────▼───────────────▼──────────────▼─────┐                │
│  │          AuthController                  │                │
│  │  • login(email, password)               │                │
│  │  • register(email, password, name)      │                │
│  │  • loginWithGoogle()                    │                │
│  │  • loginWithApple()                     │                │
│  │  • verifyEmail(code)                    │                │
│  │  • resendVerification()                 │                │
│  │  • requestPasswordReset(email)          │                │
│  │  • resetPassword(token, newpassword)    │                │
│  └──────────────────┬──────────────────────┘                │
│                     │                                        │
│  ┌──────────────────▼──────────────────────┐                │
│  │       AuthRepository                     │                │
│  │  → AuthRemoteDataSource (Dio)           │                │
│  │  → SessionManager (secure storage)      │                │
│  └──────────────────┬──────────────────────┘                │
│                     │                                        │
└─────────────────────┼────────────────────────────────────────┘
                      │ HTTPS
                      ▼
┌─────────────────────────────────────────────────────────────┐
│                   BACKEND (FastAPI)                          │
│                                                              │
│  ┌─────────────────────────────────────────────┐            │
│  │              Auth Router (/auth)              │            │
│  │                                               │            │
│  │  POST /auth/register     ← baru               │            │
│  │  POST /auth/login        ← sudah ada          │            │
│  │  POST /auth/verify-email ← baru               │            │
│  │  POST /auth/resend-verify ← baru              │            │
│  │  POST /auth/sso          ← sudah ada (fix)    │            │
│  │  POST /auth/refresh      ← sudah ada          │            │
│  │  POST /auth/forgot-password ← baru            │            │
│  │  POST /auth/reset-password  ← baru            │            │
│  └──────────────────┬──────────────────────────┘            │
│                     │                                        │
│  ┌──────────────────▼──────────────────────────┐            │
│  │              AuthService                      │            │
│  │  • register_user(email, password, name)      │            │
│  │  • authenticate_user(email, password)        │            │
│  │  • verify_email(code)                        │            │
│  │  • verify_sso_token(id_token, provider)      │            │
│  │  • generate_tokens_for_user(user)            │            │
│  │  • refresh_token(token)                      │            │
│  └──────────────────┬──────────────────────────┘            │
│                     │                                        │
│  ┌──────────────────▼──────────────────────────┐            │
│  │          Email Service (SMTP)                 │            │
│  │  • send_verification_email(email, code)      │            │
│  │  • send_password_reset_email(email, link)    │            │
│  │  → Gmail SMTP (free) atau Resend (free tier) │            │
│  └───────────────────────────────────────────────┘            │
│                                                              │
│  ┌───────────────────────────────────────────────┐           │
│  │          Database (PostgreSQL)                 │           │
│  │                                               │           │
│  │  users table (updated):                       │           │
│  │  • id, email, username, password_hash         │           │
│  │  • full_name, role, is_active                 │           │
│  │  • is_verified, verification_code             │           │
│  │  • auth_provider (local/google/apple)         │           │
│  │  • reset_token, reset_token_expires           │           │
│  │  • created_at, updated_at                     │           │
│  └───────────────────────────────────────────────┘           │
└─────────────────────────────────────────────────────────────┘
```

---

## 2. User Flow — Email Registration

```
User buka app
    │
    ▼
Splash Screen (1 detik)
    │
    ▼
Ada session token valid?
    │
    ├─ YA → Dashboard
    │
    └─ TIDAK → Login Screen
                │
                │ User tap "Daftar"
                ▼
            Register Screen
                │
                │ Input: Nama, Email, Password
                ▼
            POST /auth/register
                │
                ├─ Email sudah terdaftar?
                │   → Error: "Email sudah terdaftar"
                │
                ├─ Password < 8 char?
                │   → Error: "Password minimal 8 karakter"
                │
                └─ Berhasil?
                    │
                    │ Backend:
                    │ 1. Hash password (bcrypt)
                    │ 2. Generate verification code (6 digit)
                    │ 3. Simpan ke DB (is_verified=false)
                    │ 4. Kirim email verifikasi via SMTP
                    │
                    ▼
                Verify Email Screen
                    │
                    │ Tampilkan: "Kode verifikasi telah dikirim ke {email}"
                    │ User input: 6-digit code
                    │
                    ▼
                POST /auth/verify-email
                    │
                    ├─ Code salah?
                    │   → Error: "Kode verifikasi salah"
                    │
                    ├─ Code expired (>24 jam)?
                    │   → Error: "Kode kedaluwarsa, kirim ulang"
                    │
                    └─ Code benar?
                        │
                        │ Backend:
                        │ 1. Set is_verified=true
                        │ 2. Generate JWT access + refresh token
                        │
                        ▼
                    Dashboard (authenticated)
```

---

## 3. User Flow — Email Login

```
Login Screen
    │
    │ Input: Email, Password
    ▼
POST /auth/login
    │
    ├─ Email tidak terdaftar?
    │   → Error: "Email atau password salah"
    │       (jangan bilang "email tidak terdaftar" — security)
    │
    ├─ Password salah?
    │   → Error: "Email atau password salah"
    │
    ├─ Email belum diverifikasi?
    │   → Error: "Email belum diverifikasi"
    │   → Redirect ke Verify Email Screen
    │
    └─ Berhasil?
        │
        │ Backend: Generate JWT tokens
        │ Mobile: Save tokens to secure storage
        │
        ▼
    Dashboard (authenticated)
```

---

## 4. User Flow — Google SSO (Zero Budget)

```
Login Screen
    │
    │ User tap "Masuk dengan Google"
    ▼
google_sign_in package initiate OAuth flow
    │
    │ 1. Browser/System sheet buka Google login
    │ 2. User login dengan Google account
    │ 3. Google return: id_token + access_token + profile
    │
    ▼
Mobile dapat Google id_token
    │
    │ Kirim ke backend:
    │ POST /auth/sso
    │ Body: { provider: "google", id_token: "...", email: "...", full_name: "..." }
    │
    ▼
Backend verify id_token
    │
    │ 1. Decode id_token JWT
    │ 2. Verify Google's signature (via Google public keys)
    │    → https://www.googleapis.com/oauth2/v3/certs
    │ 3. Verify audience (client_id)
    │ 4. Verify expiry
    │
    ├─ Token invalid?
    │   → Error: "Token SSO tidak valid"
    │
    └─ Token valid?
        │
        │ 1. Cari user by email di DB
        │ 2. Jika tidak ada → auto-provision (JIT)
        │    → is_verified=true (Google sudah verifikasi)
        │    → auth_provider="google"
        │ 3. Generate JWT tokens
        │
        ▼
    Dashboard (authenticated)
```

### Setup Google SSO (Gratis)

1. Buka **Google Cloud Console** (https://console.cloud.google.com) — gratis
2. Buat project baru atau pilih existing
3. Enable **Google+ API** (atau Google Identity Services)
4. Buat **OAuth 2.0 Client ID**:
   - Application type: Android (untuk Play Store) + iOS
   - Package name: `com.praikira.app` (sesuai aplikasi)
   - SHA-1 fingerprint: dari keystore Android
5. Download `google-services.json` (Android) dan `GoogleService-Info.plist` (iOS)
6. Tambahkan `google_sign_in: ^6.2.1` ke `pubspec.yaml`
7. Config di Flutter: `GoogleSignIn(clientId: ...)` atau platform config

**Biaya: Rp 0** — Google OAuth2 API gratis untuk unlimited users.

---

## 5. User Flow — Apple SSO (Zero Budget)

```
Login Screen
    │
    │ User tap "Masuk dengan Apple"
    ▼
sign_in_with_apple package initiate flow
    │
    │ 1. iOS native Sign in with Apple sheet
    │ 2. User authenticate dengan Face ID/Touch ID
    │ 3. Apple return: identity_token + authorization_code
    │
    ▼
Mobile dapat Apple identity_token
    │
    │ Kirim ke backend:
    │ POST /auth/sso
    │ Body: { provider: "apple", id_token: "...", email: "...", full_name: "..." }
    │
    ▼
Backend verify Apple identity_token
    │
    │ 1. Decode JWT
    │ 2. Verify Apple's signature (via Apple public keys)
    │    → https://appleid.apple.com/auth/keys
    │ 3. Verify audience (Service ID)
    │ 4. Verify expiry
    │
    └─ Token valid?
        │
        │ Sama seperti Google: JIT provision + generate JWT
        │
        ▼
    Dashboard (authenticated)
```

### Setup Apple SSO (Gratis)

1. Apple Developer Account ($99/tahun — ini satu-satunya biaya, tapi untuk publish ke App Store saja)
2. **Sign in with Apple** gratis untuk semua Apple Developer Program members
3. Enable "Sign in with Apple" capability di Xcode
4. Tambahkan `sign_in_with_apple: ^6.1.0` ke `pubspec.yaml`

**Catatan:** Apple SSO hanya muncul di iOS. Di Android, tampilkan tombol Google saja.

---

## 6. User Flow — Email Verification (Zero Budget)

### Opsi A: Gmail SMTP (Gratis, paling simple)

```
Backend mengirim email verifikasi menggunakan Gmail SMTP:

1. User register → generate 6-digit code
2. Python smtplib kirim email:
   FROM: prakira.app@gmail.com (Gmail Anda)
   TO: user@email.com
   SUBJECT: Verifikasi Email PRAKIRA
   BODY: Kode verifikasi Anda: 123456

3. User input code di app
4. Backend verify code
```

**Setup Gmail SMTP (gratis):**
1. Buat Gmail account khusus: `prakira.noreply@gmail.com`
2. Enable 2-Factor Authentication
3. Generate **App Password** (Google Account → Security → App Passwords)
4. Set env vars:
   ```
   SMTP_HOST=smtp.gmail.com
   SMTP_PORT=587
   SMTP_USERNAME=prakira.noreply@gmail.com
   SMTP_PASSWORD=xxxx-xxxx-xxxx-xxxx  (App Password)
   SMTP_FROM_EMAIL=prakira.noreply@gmail.com
   SMTP_FROM_NAME=PRAKIRA
   ```
5. Python code menggunakan `smtplib` + `email.mime` (built-in, no install needed)

**Limit:** 500 email/hari (Gmail free tier) — cukup untuk MVP.

### Opsi B: Resend Free Tier (3000 email/bulan)

Jika butuh lebih dari 500/hari:
1. Daftar di https://resend.com (gratis, 3000 email/bulan, 100 email/hari)
2. Get API key
3. Tambahkan `resend` Python package
4. Set env: `RESEND_API_KEY=re_xxxxx`

**Limit:** 100 email/hari, 3000/bulan.

### Verifikasi Code Logic

```python
import secrets, string

def generate_verification_code() -> str:
    """Generate 6-digit numeric code."""
    return ''.join(secrets.choice(string.digits) for _ in range(6))

# Code expires in 24 hours
# Max 5 verification attempts
# Resend cooldown: 60 seconds
```

---

## 7. User Flow — Password Reset (Zero Budget)

```
Login Screen
    │
    │ User tap "Lupa password?"
    ▼
Forgot Password Screen
    │
    │ Input: Email
    ▼
POST /auth/forgot-password
    │
    │ Backend:
    │ 1. Cari user by email
    │ 2. Jika ada → generate reset token (UUID)
    │ 3. Set reset_token_expires = now + 1 hour
    │ 4. Kirim email dengan link:
    │    https://prakira.app/reset?token=xxxx
    │    atau kirim 6-digit code (sama seperti verifikasi)
    │
    │ Selalu return 200 OK (jangan expose apakah email ada atau tidak)
    │
    ▼
Reset Password Screen
    │
    │ Input: Code/token + New Password
    ▼
POST /auth/reset-password
    │
    │ Backend:
    │ 1. Verify reset token (valid + not expired)
    │ 2. Hash new password
    │ 3. Clear reset token
    │ 4. Return JWT tokens (auto-login)
    │
    ▼
Dashboard (authenticated)
```

---

## 8. Database Schema — Updated Users Table

```sql
-- Migration: Update users table for email auth

ALTER TABLE users 
    ADD COLUMN email VARCHAR(255) UNIQUE,
    ADD COLUMN full_name VARCHAR(255),
    ADD COLUMN is_verified BOOLEAN DEFAULT FALSE,
    ADD COLUMN verification_code VARCHAR(6),
    ADD COLUMN verification_code_expires TIMESTAMP,
    ADD COLUMN verification_attempts INTEGER DEFAULT 0,
    ADD COLUMN auth_provider VARCHAR(20) DEFAULT 'local',
    ADD COLUMN reset_token VARCHAR(255),
    ADD COLUMN reset_token_expires TIMESTAMP;

-- Make email the primary identifier (username becomes optional/derived)
UPDATE users SET email = username WHERE email IS NULL AND username LIKE '%@%';
UPDATE users SET auth_provider = 'local' WHERE auth_provider IS NULL;

-- Index for email lookups
CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_reset_token ON users(reset_token);
```

---

## 9. Backend API Endpoints — Complete List

### Baru ditambahkan:

| Endpoint | Method | Auth | Body | Response |
|---|---|---|---|---|
| `/auth/register` | POST | Public | `{email, password, full_name}` | `{message: "Verifikasi dikirim"}` |
| `/auth/verify-email` | POST | Public | `{email, code}` | `{access_token, refresh_token}` |
| `/auth/resend-verify` | POST | Public | `{email}` | `{message: "Kode dikirim ulang"}` |
| `/auth/forgot-password` | POST | Public | `{email}` | `{message: "Reset dikirim jika email terdaftar"}` |
| `/auth/reset-password` | POST | Public | `{email, code, new_password}` | `{access_token, refresh_token}` |

### Sudah ada (perlu fix):

| Endpoint | Method | Status | Fix Needed |
|---|---|---|---|
| `/auth/login` | POST | Ada | Ganti `username` → `email` |
| `/auth/refresh` | POST | Ada | OK, no change |
| `/auth/sso` | POST | Ada | Fix: verify id_token, fix `create()` → `save()` |

---

## 10. Mobile Screens — Complete List

### Baru ditambahkan:

| Screen | Route | Purpose |
|---|---|---|
| `RegisterScreen` | `/register` | Form daftar: nama, email, password |
| `VerifyEmailScreen` | `/verify-email` | Input 6-digit code, resend button |
| `ForgotPasswordScreen` | `/forgot-password` | Input email untuk reset |
| `ResetPasswordScreen` | `/reset-password` | Input code + new password |

### Sudah ada (perlu update):

| Screen | Status | Fix Needed |
|---|---|---|
| `LoginScreen` | Ada | Ganti username→email, tambah link "Daftar" dan "Lupa password?", fix SSO |
| `SplashScreen` | Ada | OK, no change |

---

## 11. Security Considerations

1. **Password policy**: min 8 karakter, kombinasi huruf dan angka
2. **Rate limiting**: 
   - Login: 5 percobaan per 15 menit per IP
   - Register: 3 per jam per IP
   - Verify: 5 percobaan per code
   - Resend: 1 per 60 detik
3. **SSO token verification**: Backend WAJIB verify Google/Apple id_token, jangan trust client
4. **Email enumeration**: Register/forgot-password selalu return message yang sama regardless of email existence
5. **Verification code**: 6-digit, expires 24h, max 5 attempts
6. **Reset token**: UUID, expires 1h, single-use
7. **JWT**: access 30min, refresh 7 days (already configured)

---

## 12. Implementation Priority

### Fase 1 (Core — wajib untuk MVP):
1. Backend: Update users table (add email, verification fields)
2. Backend: `/auth/register` endpoint
3. Backend: `/auth/verify-email` endpoint
4. Backend: Fix `/auth/login` (email instead of username)
5. Backend: Email service (Gmail SMTP)
6. Mobile: Register screen
7. Mobile: Verify email screen
8. Mobile: Update login screen (email field + register link)

### Fase 2 (SSO):
9. Backend: Fix `/auth/sso` (verify id_token)
10. Mobile: Google Sign-In integration
11. Mobile: Apple Sign-In integration (iOS only)

### Fase 3 (Password reset):
12. Backend: `/auth/forgot-password` + `/auth/reset-password`
13. Mobile: Forgot/reset password screens

---

## 13. Environment Variables Tambahan

```env
# Email Service (Gmail SMTP)
SMTP_HOST=smtp.gmail.com
SMTP_PORT=587
SMTP_USERNAME=prakira.noreply@gmail.com
SMTP_PASSWORD=your-app-password-here
SMTP_FROM_EMAIL=prakira.noreply@gmail.com
SMTP_FROM_NAME=PRAKIRA

# Google SSO
GOOGLE_OAUTH_CLIENT_ID=your-client-id.apps.googleusercontent.com

# Apple SSO
APPLE_SERVICE_ID=com.prakira.app
APPLE_TEAM_ID=your-team-id
APPLE_KEY_ID=your-key-id
APPLE_PRIVATE_KEY_PATH=/path/to/AuthKey_XXXX.p8
```
