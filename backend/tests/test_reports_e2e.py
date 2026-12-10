"""End-to-end citizen report lifecycle + 90-day photo retention tests (R-11)."""
from datetime import datetime, timedelta, timezone
from io import BytesIO
from pathlib import Path
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from PIL import Image
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.live_conditions_service import LiveConditionsService
from app.api.v1.services.report_service import ReportService
from app.api.v1.services.report_trust_service import ReportTrustService
from app.config.report_settings import get_report_settings
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import (
    SQLReportRepository,
    haversine_distance_m,
)


def _make_jpeg_bytes() -> bytes:
    buf = BytesIO()
    Image.new("RGB", (64, 64), color=(30, 144, 255)).save(buf, format="JPEG")
    return buf.getvalue()


@pytest_asyncio.fixture
async def e2e_session(tmp_path: Path, monkeypatch):
    FeatureFlagService.invalidate_cache()
    ReportService.invalidate_summary_cache()
    LiveConditionsService._cache.clear()
    monkeypatch.setenv("REPORT__PHOTO_STORAGE_ROOT", str(tmp_path / "photos"))
    get_report_settings.cache_clear()

    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add_all(
            [
                UserModel(id="u-1", username="u1", email="u1@prakira.id", password_hash="h"),
                UserModel(id="u-2", username="u2", email="u2@prakira.id", password_hash="h"),
                UserModel(id="u-3", username="u3", email="u3@prakira.id", password_hash="h"),
                UserModel(id="admin", username="admin", email="admin@prakira.id", password_hash="h"),
                AreaModel(
                    id="area-pkp",
                    code="BTN-PKP",
                    name="Pondok Kacang Prima",
                    province="Banten",
                    city="Kota Tangerang Selatan",
                    district="Pondok Aren",
                    village="Pondok Kacang Barat",
                    postal_code="15226",
                    latitude=-6.2568,
                    longitude=106.6871,
                    elevation=18.0,
                    area_size=2.5,
                    timezone="Asia/Jakarta",
                    status="ACTIVE",
                ),
            ]
        )
        await session.commit()
        yield session

    FeatureFlagService.invalidate_cache()
    ReportService.invalidate_summary_cache()
    LiveConditionsService._cache.clear()
    get_report_settings.cache_clear()
    await engine.dispose()


@pytest.mark.asyncio
async def test_citizen_report_e2e_lifecycle_and_photo_retention(e2e_session: AsyncSession):
    current_user = {"id": "u-1", "role": Role.USER}
    app.dependency_overrides[get_session_dependency] = lambda: e2e_session
    app.dependency_overrides[get_current_user] = lambda: SecurityContext(
        principal_id=current_user["id"],
        principal_type="user",
        authentication_method="jwt",
        roles=[current_user["role"]],
    )

    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            now = datetime.now(timezone.utc)
            payload = {
                "client_report_id": "11111111-1111-4111-8111-111111111111",
                "lat": -6.256812,
                "lng": 106.687123,
                "gps_accuracy_m": 12.0,
                "location_source": "gps",
                "level_code": 2,
                "trend": "rising",
                "spot_type": "street",
                "observed_at": now.isoformat(),
            }

            # 1. Disabled by default -> 404
            res_off = await client.post("/api/v1/reports", json=payload)
            assert res_off.status_code == 404

            # 2. Admin enables citizen_reports_enabled + citizen_report_photos
            current_user["id"], current_user["role"] = "admin", Role.ADMIN
            assert (
                await client.put(
                    "/api/v1/admin/flags/citizen_reports_enabled",
                    json={"enabled": True},
                )
            ).status_code == 200
            assert (
                await client.put(
                    "/api/v1/admin/flags/citizen_report_photos",
                    json={"enabled": True},
                )
            ).status_code == 200

            # 3. User 1 submits report (201) + idempotent retry (200)
            current_user["id"], current_user["role"] = "u-1", Role.USER
            res_create = await client.post("/api/v1/reports", json=payload)
            assert res_create.status_code == 201
            report_id = res_create.json()["id"]

            res_retry = await client.post("/api/v1/reports", json=payload)
            assert res_retry.status_code == 200
            assert res_retry.json()["id"] == report_id

            # 4. User 1 uploads photo
            res_photo = await client.post(
                f"/api/v1/reports/{report_id}/photo",
                files={"file": ("flood.jpg", _make_jpeg_bytes(), "image/jpeg")},
            )
            assert res_photo.status_code == 201
            photo_id = res_photo.json()["photo_id"]

            # 5. User 2 & User 3 confirm still_there -> corroborated
            current_user["id"] = "u-2"
            r_c1 = await client.post(
                f"/api/v1/reports/{report_id}/confirm",
                json={"kind": "still_there"},
            )
            assert r_c1.status_code == 200
            assert r_c1.json()["status"] == "pending"

            current_user["id"] = "u-3"
            r_c2 = await client.post(
                f"/api/v1/reports/{report_id}/confirm",
                json={"kind": "still_there"},
            )
            assert r_c2.status_code == 200
            assert r_c2.json()["status"] == "corroborated"

            # 6. Nearby endpoint returns public rounded coordinates (not exact)
            r_nearby = await client.get(
                "/api/v1/reports/nearby",
                params={"lat": -6.2568, "lng": 106.6871},
            )
            assert r_nearby.status_code == 200
            item = r_nearby.json()["items"][0]
            assert item["status"] == "corroborated"
            assert item["has_photo"] is True
            assert (item["lat"], item["lng"]) != (-6.2568, 106.6871)
            shift_m = haversine_distance_m(-6.2568, 106.6871, item["lat"], item["lng"])
            assert 45.0 <= shift_m <= 125.0

        # 7. Simulate 91 days later -> photo retention cleanup deletes file & clears photo_id
        repo = SQLReportRepository(e2e_session)
        photo = await repo.get_photo_by_id(photo_id)
        assert photo is not None
        photo_path = Path(photo.storage_path)
        assert photo_path.exists()

        deleted = await ReportTrustService(e2e_session, repo=repo).cleanup_expired_photos(
            now=now + timedelta(days=91)
        )
        assert deleted == 1
        assert not photo_path.exists()
        assert await repo.get_photo_by_id(photo_id) is None

        rep = await repo.get_by_id(report_id)
        assert rep is not None
        assert rep.photo_id is None
    finally:
        app.dependency_overrides.clear()
