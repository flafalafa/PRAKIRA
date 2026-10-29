# Pelacak Tugas (TASKS.md)

Dokumen ini melacak tugas-tugas yang sedang berlangsung, pencapaian (milestones), dan peta jalan pengembangan untuk PRAKIRA.

## Alur Kerja Pengembangan
Riset ➔ Kebutuhan ➔ Aturan Bisnis ➔ Cerita Pengguna ➔ Desain ➔ Pengembangan ➔ Pengujian ➔ Penerapan (Deployment)

---

## Status Saat Ini (Fase 1) — Diperbarui 29 Oktober 2026

- [x] Pembuatan Repositori
- [x] File Fondasi (README, PROJECT, AGENTS, dll.)
- [x] Riset
- [x] Kebutuhan Produk (PRD)
- [x] Cerita Pengguna (User Story)
- [x] Desain Arsitektur
- [x] Skema Database (PostgreSQL + Supabase + Alembic migrations)
- [x] Desain API (FastAPI REST — 50+ endpoints)
- [x] Kerangka Awal Mobile (Flutter + Riverpod + Clean Architecture)
- [x] Kerangka Awal Backend (FastAPI + SQLAlchemy + Redis)
- [x] Prototipe Mesin AI (Multi-disaster ML model — `multi_disaster_model.pkl`)
- [x] Pengujian (Backend pytest — unit & integration tests)
- [x] Penerapan (Deployment) — VPS IDCloudHost Jakarta, Docker + docker-compose

## Fitur MVP — Status Implementasi

- [x] Pendaftaran & Autentikasi (Login/Register/SSO/Forgot Password/Verify Email)
- [x] Dasbor Risiko Banjir (Dashboard widgets + live telemetry)
- [ ] Integrasi Radar Hujan (data cuaca sudah tersedia via weather service)
- [x] Tampilan Arah Angin (terintegrasi di weather data)
- [x] Pemantauan Sungai (8 stasiun sensor — Katulampa, Depok, Manggarai, dll.)
- [x] Logika Prediksi Banjir (Decision Engine — multi-disaster ML model)
- [x] Sistem Notifikasi Push (Firebase FCM — notification handlers)
- [ ] Garis Waktu (Timeline) Banjir
- [ ] Riwayat Banjir
- [x] Peta Interaktif (Map feature dengan sensor markers)

## Infrastruktur & DevOps

- [x] VPS Backend — `103.181.143.205:8000` (IDCloudHost Jakarta)
- [x] Docker + docker-compose deployment
- [x] GitHub CI/CD workflow (`.github/workflows/ci.yml`)
- [x] Deploy scripts (`deploy_to_vps.sh`, `auto_deploy.py`)
- [ ] Domain setup (`api.prakira.id`) + HTTPS/SSL
- [ ] Play Store release

## Backlog — Fase 2

- [ ] Pendaftaran Rumah (home registration for personalized alerts)
- [ ] Multi-language support (EN/ID)
- [ ] Offline mode & data caching
- [ ] Push notification scheduling & custom alert zones
- [ ] Admin dashboard (web)
- [ ] Historical analytics & trend charts
