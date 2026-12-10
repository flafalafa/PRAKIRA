"""Unit and API tests for F-01 Feature Flags."""
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import (
    KNOWN_FEATURE_FLAGS,
    FeatureFlagService,
)
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.area import AreaModel
from app.persistence.models.feature_flag import FeatureFlagAuditModel


@pytest_asyncio.fixture
async def async_session():
    FeatureFlagService.invalidate_cache()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    session_factory = async_sessionmaker(
        engine, class_=AsyncSession, expire_on_commit=False
    )
    async with session_factory() as session:
        session.add(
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
            )
        )
        await session.commit()
        yield session

    FeatureFlagService.invalidate_cache()
    await engine.dispose()


@pytest.mark.asyncio
async def test_all_flags_default_disabled(async_session: AsyncSession):
    service = FeatureFlagService(async_session)
    flags = await service.get_all_flags(area_id="area-pkp", user_id="user-1")
    assert set(flags.keys()) == set(KNOWN_FEATURE_FLAGS)
    assert all(val is False for val in flags.values())
    assert await service.is_enabled("unknown_flag_xyz") is False


@pytest.mark.asyncio
async def test_area_override_and_allowlist_and_audit(async_session: AsyncSession):
    service = FeatureFlagService(async_session)

    # Enable globally with allowlist
    await service.update_flag(
        key="citizen_reports_enabled",
        enabled=True,
        scope_area_id=None,
        config={"allowlist_user_ids": ["user-allow"]},
        changed_by="admin-1",
    )
    assert await service.is_enabled("citizen_reports_enabled", user_id="user-allow") is True
    assert await service.is_enabled("citizen_reports_enabled", user_id="user-other") is False

    # Area override disables it specifically for area-pkp
    await service.update_flag(
        key="citizen_reports_enabled",
        enabled=False,
        scope_area_id="area-pkp",
        config={},
        changed_by="admin-1",
    )
    assert (
        await service.is_enabled(
            "citizen_reports_enabled", area_id="area-pkp", user_id="user-allow"
        )
        is False
    )
    assert (
        await service.is_enabled(
            "citizen_reports_enabled", area_id="area-other", user_id="user-allow"
        )
        is True
    )

    # Verify audit entries recorded
    audits = (
        await async_session.execute(
            select(FeatureFlagAuditModel).order_by(FeatureFlagAuditModel.id.asc())
        )
    ).scalars().all()
    assert len(audits) == 2
    assert audits[0].old_enabled is None and audits[0].new_enabled is True
    assert audits[1].old_enabled is None and audits[1].new_enabled is False
    assert audits[1].changed_by == "admin-1"


@pytest.mark.asyncio
async def test_flags_endpoints_auth_rbac_validation_and_kill_switch(
    async_session: AsyncSession,
):
    async def override_get_session():
        yield async_session

    app.dependency_overrides[get_session_dependency] = override_get_session

    try:
        transport = ASGITransport(app=app)
        async with AsyncClient(transport=transport, base_url="http://test") as client:
            # 1. Unauthenticated request rejected
            resp_unauth = await client.get("/api/v1/config/flags")
            assert resp_unauth.status_code == 401

            # 2. Regular user can read flags (all false by default)
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="user-1",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.USER],
            )
            resp_user_get = await client.get("/api/v1/config/flags?area_id=area-pkp")
            assert resp_user_get.status_code == 200
            body = resp_user_get.json()
            assert body["flags"]["citizen_report_live_effect"] is False

            # 3. Regular user forbidden from admin endpoint
            resp_user_put = await client.put(
                "/api/v1/admin/flags/citizen_report_live_effect",
                json={"enabled": True},
            )
            assert resp_user_put.status_code == 403

            # 4. Admin updates flag + rejects unknown field / unknown flag
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="admin-1",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.ADMIN],
            )
            resp_extra = await client.put(
                "/api/v1/admin/flags/citizen_report_live_effect",
                json={"enabled": True, "unexpected": 1},
            )
            assert resp_extra.status_code == 422

            resp_unknown = await client.put(
                "/api/v1/admin/flags/nonexistent_flag",
                json={"enabled": True},
            )
            assert resp_unknown.status_code == 404

            resp_admin_on = await client.put(
                "/api/v1/admin/flags/citizen_report_live_effect",
                json={"enabled": True, "scope_area_id": "area-pkp"},
            )
            assert resp_admin_on.status_code == 200
            assert resp_admin_on.json()["enabled"] is True

            resp_after_on = await client.get("/api/v1/config/flags?area_id=area-pkp")
            assert resp_after_on.json()["flags"]["citizen_report_live_effect"] is True

            # 5. Kill switch disables immediately
            resp_admin_off = await client.put(
                "/api/v1/admin/flags/citizen_report_live_effect",
                json={"enabled": False, "scope_area_id": "area-pkp"},
            )
            assert resp_admin_off.status_code == 200

            resp_after_off = await client.get("/api/v1/config/flags?area_id=area-pkp")
            assert resp_after_off.json()["flags"]["citizen_report_live_effect"] is False
    finally:
        app.dependency_overrides.clear()
