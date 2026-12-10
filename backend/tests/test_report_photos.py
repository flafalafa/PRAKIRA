"""Tests for R-04 photo upload, magic bytes, EXIF stripping, and admin access."""
import io
import os
from datetime import datetime, timezone
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from PIL import Image
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.config.report_settings import get_report_settings
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.user import UserModel


@pytest_asyncio.fixture
async def photo_env(tmp_path, monkeypatch):
    FeatureFlagService.invalidate_cache()
    monkeypatch.setenv("REPORT__PHOTO_STORAGE_ROOT", str(tmp_path))
    get_report_settings.cache_clear()

    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add(
            UserModel(
                id="u-1",
                username="u1@prakira.id",
                email="u1@prakira.id",
                password_hash="h",
            )
        )
        await session.commit()
        yield session, tmp_path

    get_report_settings.cache_clear()
    FeatureFlagService.invalidate_cache()
    await engine.dispose()


def _make_jpeg_with_exif(width: int = 2000, height: int = 1000) -> bytes:
    img = Image.new("RGB", (width, height), color=(37, 99, 235))
    exif = Image.Exif()
    exif[271] = "TestCameraMaker"  # Make tag
    buf = io.BytesIO()
    img.save(buf, format="JPEG", exif=exif)
    return buf.getvalue()


@pytest.mark.asyncio
async def test_photo_upload_validation_exif_strip_and_delete(photo_env):
    session, tmp_path = photo_env
    flags = FeatureFlagService(session)
    await flags.update_flag(
        key="citizen_reports_enabled",
        enabled=True,
        scope_area_id=None,
        config={},
        changed_by="admin-1",
    )
    await flags.update_flag(
        key="citizen_report_photos",
        enabled=True,
        scope_area_id=None,
        config={},
        changed_by="admin-1",
    )

    async def override_db():
        yield session

    app.dependency_overrides[get_session_dependency] = override_db
    app.dependency_overrides[get_current_user] = lambda: SecurityContext(
        principal_id="u-1",
        principal_type="user",
        authentication_method="jwt",
        roles=[Role.USER],
    )
    try:
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            rep = await client.post(
                "/api/v1/reports",
                json={
                    "client_report_id": "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa",
                    "lat": -6.2568,
                    "lng": 106.6871,
                    "level_code": 3,
                    "observed_at": datetime.now(timezone.utc).isoformat(),
                },
            )
            assert rep.status_code == 201
            report_id = rep.json()["id"]

            # 1. > 2 MB rejected with 413
            oversized = b"\xff\xd8\xff" + (b"\x00" * (2 * 1024 * 1024 + 10))
            r_big = await client.post(
                f"/api/v1/reports/{report_id}/photo",
                files={"file": ("big.jpg", oversized, "image/jpeg")},
            )
            assert r_big.status_code == 413

            # 2. Fake .jpg non-image rejected with 415
            r_fake = await client.post(
                f"/api/v1/reports/{report_id}/photo",
                files={"file": ("fake.jpg", b"not-a-real-image-file", "image/jpeg")},
            )
            assert r_fake.status_code == 415

            # 3. Valid JPEG with EXIF -> WebP, resized <= 1600, EXIF stripped
            jpeg_bytes = _make_jpeg_with_exif(2000, 1000)
            r_ok = await client.post(
                f"/api/v1/reports/{report_id}/photo",
                files={"file": ("flood.jpg", jpeg_bytes, "image/jpeg")},
            )
            assert r_ok.status_code == 201
            data = r_ok.json()
            assert data["width"] == 1600
            assert data["height"] == 800

            # 4. Second photo rejected -> 409
            r_dup = await client.post(
                f"/api/v1/reports/{report_id}/photo",
                files={"file": ("flood2.jpg", jpeg_bytes, "image/jpeg")},
            )
            assert r_dup.status_code == 409

            # 5. Normal user cannot view admin photo -> 403
            r_non_admin = await client.get(f"/api/v1/admin/reports/{report_id}/photo")
            assert r_non_admin.status_code == 403

            # 6. Admin can view WebP and EXIF is empty
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="admin-1",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.ADMIN],
            )
            r_admin = await client.get(f"/api/v1/admin/reports/{report_id}/photo")
            assert r_admin.status_code == 200
            assert r_admin.headers["content-type"].startswith("image/webp")
            with Image.open(io.BytesIO(r_admin.content)) as saved_img:
                assert len(saved_img.getexif()) == 0

            # 7. Owner delete removes file from disk
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="u-1",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.USER],
            )
            r_del = await client.delete(f"/api/v1/reports/{report_id}")
            assert r_del.status_code == 204
            webp_files = list(tmp_path.rglob("*.webp"))
            assert len(webp_files) == 0
    finally:
        app.dependency_overrides.clear()
