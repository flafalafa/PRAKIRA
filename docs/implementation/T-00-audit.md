# T-00 — Audit Repo PRAKIRA

**Tanggal Audit:** 9 Desember 2026  
**Tujuan:** Memetakan konvensi kode, arsitektur, scheduler, alur prediksi/pemicu sirine, cache, struktur Flutter, dan baseline test sebelum mengerjakan `F-01`, `R-01..R-18`, dan `O-01..O-14`.

---

## 1. Backend (`backend/`)

### 1.1 Struktur `app/`
Direktori di dalam `backend/app/`:
- `api/` (routers `v1/`, `dependencies/`, `mappers/`, `schemas/`, `services/`, `security/`, `protection/`, `validation/`)
- `collectors/` (`providers/bmkg/`, `openweather/`, `rainviewer/`, `river/`, `dsda/`, `weather/`)
- `config/` (`settings.py`, `constants.py`, `environment.py`, `paths.py`, `validators.py`)
- `core/` (`bootstrap.py`, `logger.py`, `logging_config.py`, `exceptions.py`)
- `database/`, `entities/`, `exceptions/`, `health/`, `integration/`, `middlewares/`
- `notification/` (`providers/fcm/`, `preferences/`, `scheduler/`, `history/`, `policy/`)
- `persistence/` (`models/`, `repositories/`, `mappers/`, `engine.py`, `lifecycle.py`, `metadata.py`, `registry.py`, `session.py`)
- `pipeline/`, `prediction/`, `repositories/`, `scheduler/`, `schemas/`, `services/`, `unit_of_work/`, `utils/`
- Entrypoints: `backend/app/main.py`, `backend/app/application.py`, `backend/app/lifespan.py`.

### 1.2 Dependency Auth
- Lokasi: `backend/app/api/security/dependencies.py`
- Fungsi yang tersedia: `get_current_user(request: Request) -> SecurityContext`, `require_role(role: Role)`, `require_permission(permission: Permission)` (menggunakan `AuthenticationRegistry` dengan `JWTAuthenticationProvider` dan `APIKeyAuthenticationProvider`).

### 1.3 Pola Unit of Work & Repository
- **Unit of Work:** `backend/app/unit_of_work/manager.py` (`get_uow_dependency`), `interfaces.py` (`IUnitOfWork`), `factory.py` (`create_uow`), `context.py`.
- **Contoh Repository Nyata:** `backend/app/persistence/repositories/area_repository.py` (`SQLAreaRepository` mengimplementasikan `IAreaRepository`, menerima `AsyncSession`, memetakan ORM ↔ Entity lewat `_to_domain` / `_to_model`).
- **Temuan Penting Tipe Foreign Key (FK):**
  - `users.id` (`backend/app/persistence/models/user.py`) bertipe `String(36)` (bukan PostgreSQL native `uuid`).
  - `areas.id` (`backend/app/persistence/models/area.py`) bertipe `String` (bukan `uuid`).
  - `flood_predictions.id` & `area_id` (`backend/app/persistence/models/prediction.py`) bertipe `String(36)`.
  - **Konsekuensi:** Semua tabel baru yang berelasi ke `users(id)` atau `areas(id)` (`F-01`, `R-01`, `O-13`) wajib memakai `String(36)` / `String` agar kompatibel dengan PostgreSQL maupun SQLite test.

### 1.4 Konfigurasi (`settings` / env)
- Lokasi: `backend/app/config/settings.py`
- Menggunakan `pydantic_settings.BaseSettings` (`env_file=".env"`, `env_nested_delimiter="__"`, `case_sensitive=False`).
- Sudah memiliki sub-model `FeatureFlags` (`settings.features`), `RedisSettings` (`settings.redis`), `SchedulerSettings` (`settings.scheduler`), `DatabaseSettings` (`settings.db`), `JWTSettings`, `FirebaseSettings`, `SecuritySettings`.

### 1.5 Cara Membuat Migrasi Alembic
- Konfigurasi: `backend/alembic.ini` (`script_location = alembic`, `file_template = %%(year)d%%(month)02d%%(day)02d_%%(hour)02d%%(minute)02d_%%(rev)s_%%(slug)s`) dan `backend/alembic/env.py`.
- `env.py` memanggil `register_models()` (`app.persistence.registry`) untuk memuat `target_metadata` (`app.persistence.metadata.metadata`) serta membaca `settings.db.uri`.
- File migrasi disimpan di `backend/alembic/versions/` (saat ini ada 9 migrasi).
- Perintah: `alembic revision --autogenerate -m "<deskripsi>"` lalu `alembic upgrade head`.

### 1.6 Format Error API yang Berlaku
- Lokasi: `backend/app/api/v1/error_handler.py` dan `backend/app/api/v1/schemas/errors.py`.
- Skema utama (`ApiError`):
  ```json
  {
    "error_code": "VALIDATION_ERROR",
    "message": "Request validation failed.",
    "details": {},
    "request_id": "...",
    "timestamp": "2026-12-09T...",
    "path": "/api/v1/...",
    "version": "v1"
  }
  ```

### 1.7 Lokasi Rate Limiter
- Middleware: `backend/app/api/protection/middleware.py` (`RateLimitMiddleware`, terpasang di `app/main.py`, memakai `InMemoryTokenBucketLimiter` dari `app/api/protection/limiter.py` + batas body 5 MB).
- Kebijakan per endpoint: `backend/app/api/protection/policy.py` (`EndpointPolicyConfig`, default 60 req/menit anonim, 120 req/menit auth).

---

## 2. Scheduler (Dua Scheduler Teridentifikasi)

1. **Scheduler 1 (Aktif di Produksi):** `backend/app/scheduler/tasks.py` (`run_prediction_scheduler()`)
   - Dijalankan otomatis saat startup melalui `backend/app/lifespan.py` (`asyncio.create_task(run_prediction_scheduler())`).
   - Menggunakan `SchedulerLeaderElection` berbasis database (`scheduler_state` table, `POLL_INTERVAL = 15s`, `LEASE_DURATION = 60s`).
2. **Scheduler 2 (Antrean Notifikasi In-Memory):** `backend/app/notification/scheduler/scheduler.py` (`NotificationScheduler` dengan `MemoryPriorityQueue` dan `tick()`).

**Keputusan T-00:** Semua job periodik baru (`report_status_job`, `report_evaluation_job`, `radar_ingest_job`, `bmkg_cap_job`, `rain_eval_job`, `outdoor_reminder_job`) dijalankan di **Scheduler 1 (`backend/app/scheduler/tasks.py` / `lifespan.py`)**. Tidak membuat scheduler ketiga.

---

## 3. Alur Prediksi & Jalur Pemicu Sirine/Push

1. **Live Conditions & Tier Tampilan:**
   - `backend/app/api/v1/services/live_conditions_service.py` (`LiveConditionsService.get_live_conditions_for_area`) mengambil data DSDA + `RealWeatherService` dan memanggil `FloodLikelihoodCalculator.calculate(...)`.
   - `backend/app/domain/services/flood_calculator.py` menentukan `warning_tier` (`"BAHAYA"` ≥ 70%, `"WASPADA"` ≥ 35%, `"RENDAH"` < 35%).
2. **Pemicu Alert & Push Peringatan Darurat (Backend):**
   - `backend/app/api/v1/services/prediction_generation_service.py` (`_evaluate_and_persist_alert`) mengevaluasi entitas `FloodPrediction` (`risk_level` dari `RiskClassificationPolicy`) lewat `AlertRuleService.evaluate(prediction)`, menyimpan `Alert`, lalu memanggil `NotificationDispatcher.dispatch_alert` (`backend/app/api/v1/services/notification_dispatcher.py`).
3. **Pemicu Sirine Android (Mobile):**
   - `mobile/lib/core/services/emergency_alarm_service.dart` memanggil `MethodChannel('com.prakira.app/emergency_alarm')` → `triggerEmergencyAlarm` di `mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt`.
   - Saat ini hanya dipicu dari tombol uji coba di `mobile/lib/features/profile/presentation/screens/profile_screen.dart` (tidak membaca `live_conditions.warning_tier`).
4. **Pengaman Aturan Keselamatan:**
   - `engine_tier` (hasil murni engine) dan `effective_tier` (setelah korroborasi laporan warga) disimpan & dikirim terpisah.
   - `AlertRuleService`, `NotificationDispatcher`, dan `EmergencyAlarmService` **hanya** membaca `engine_tier` / `risk_level` engine, tidak pernah `effective_tier`.

---

## 4. Cache (Redis & In-Memory)

- `backend/app/config/settings.py` memiliki placeholder `RedisSettings` (`url: str | None = None`).
- Paket `redis` belum ada di `backend/requirements.txt` dan belum ada service `redis` di `backend/docker-compose.yml`.
- Saat ini `LiveConditionsService` (`live_conditions_service.py`) memakai dictionary in-memory `cls._cache` dengan key `f"live_{area_id}"`, dan `RateLimitMiddleware` memakai `InMemoryTokenBucketLimiter`.
- **Asumsi Konservatif:** Untuk fitur baru yang memakai cache/Redis (`F-01`, `O-03`, `O-06`, `O-07`), sediakan abstraksi cache dengan dukungan Redis (bila `REDIS__URL` terkonfigurasi) dan fallback in-memory aman untuk dev/test.

---

## 5. Flutter (`mobile/`)

- **Struktur `lib/features/`:** `alerts`, `areas`, `auth`, `dashboard`, `main`, `map`, `notifications`, `predictions`, `profile`, `showcase`.
- **Service Locator:** `mobile/lib/core/di/service_locator.dart` (`ServiceLocator.instance`).
- **Router / Navigasi:** `mobile/lib/app/router.dart` (`AppRouter.generateRoute`).
- **Tema & Warna Utama:** `mobile/lib/app/theme/app_theme.dart` (`AppTheme.lightTheme`, `darkTheme`), `app_colors.dart` (`AppColors.blue700` / `#2563EB`), `app_typography.dart` (`GoogleFonts.inter()`).
- **Lokasi (`geolocator`):** `mobile/lib/core/services/location_service.dart` (`LocationService.instance.getCurrentLocation()`, dengan bounding box Jabodetabek + reverse-geocoding OpenStreetMap Nominatim).
- **Channel Notifikasi Android yang Ada:** `mobile/android/app/src/main/kotlin/com/prakira/app/MainActivity.kt` mendefinisikan `EMERGENCY_CHANNEL_ID = "prakira_emergency_alerts"` (`IMPORTANCE_HIGH`, suara `R.raw.emergency_siren`).
- **Paket Penyimpanan Lokal di `mobile/pubspec.yaml`:** `flutter_secure_storage: ^9.0.0`, `shared_preferences: ^2.2.2`. Belum ada `sqflite`, `image_picker`, atau `flutter_image_compress`.

---

## 6. Kualitas & Baseline Tes

- **Perintah Tes Backend (CI):** `PYTHONPATH=. pytest -v tests/` (di `backend/`).
  - *Catatan lingkungan lokal:* Python/pytest belum terpasang natively di laptop Windows ini (hanya Microsoft Store alias); pengujian backend dijalankan di CI/Docker/Python 3.12.
- **Perintah Tes Flutter:** `C:\src\flutter\bin\flutter.bat test` (di `mobile/`).
  - **Hasil Baseline (9 Des 2026):** **27 lulus, 2 gagal**.
  - **Tes yang gagal sebelum perubahan:** `test/app/theme_test.dart` (`AppTheme lightTheme initializes correctly`, `AppTheme darkTheme initializes correctly`) karena `google_fonts` gagal memuat `Inter-Regular` tanpa `TestWidgetsFlutterBinding.ensureInitialized()`.

---

## 7. Daftar File yang Tidak Boleh Disentuh

File eksperimen di root `backend/` berikut **diabaikan dan tidak boleh diubah/dibersihkan**:
- `backend/scratch_bmkg.py`
- `backend/mock_pip.py`
- `backend/prakira_dev.db`
- `backend/logfile`
