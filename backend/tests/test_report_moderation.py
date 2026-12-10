"""API tests for R-06 Admin Moderation and Auto-Hide Citizen Flood Reports."""
from datetime import datetime, timezone
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.report_service import ReportService
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import SQLReportRepository


@pytest_asyncio.fixture
async def mod_session():
    FeatureFlagService.invalidate_cache()
    ReportService.invalidate_summary_cache()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add_all(
            [
                UserModel(
                    id="u-1",
                    username="u1@prakira.id",
                    email="u1@prakira.id",
                    password_hash="h",
                ),
                UserModel(
                    id="u-2",
                    username="u2@prakira.id",
                    email="u2@prakira.id",
                    password_hash="h",
                ),
                UserModel(
                    id="u-3",
                    username="u3@prakira.id",
                    email="u3@prakira.id",
                    password_hash="h",
                ),
                UserModel(
                    id="admin-1",
                    username="admin@prakira.id",
                    email="admin@prakira.id",
                    password_hash="h",
                ),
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
    await engine.dispose()


@pytest.mark.asyncio
async def test_non_admin_forbidden_on_admin_report_routes(mod_session: AsyncSession):
    app.dependency_overrides[get_session_dependency] = lambda: mod_session
    app.dependency_overrides[get_current_user] = lambda: SecurityContext(
        principal_id="u-1",
        principal_type="user",
        authentication_method="jwt",
        roles=[Role.USER],
    )
    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            r_list = await client.get("/api/v1/admin/reports")
            assert r_list.status_code == 403
            r_mod = await client.patch(
                "/api/v1/admin/reports/rep-1/moderate",
                json={"action": "hide"},
            )
            assert r_mod.status_code == 403
    finally:
        app.dependency_overrides.clear()


@pytest.mark.asyncio
async def test_auto_hide_and_admin_moderation_actions(mod_session: AsyncSession):
    repo = SQLReportRepository(mod_session)
    now = datetime.now(timezone.utc)
    rep = await repo.create_report(
        user_id="u-1",
        client_report_id="c-mod-1",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="rising",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
    )
    await mod_session.commit()

    service = ReportService(mod_session)
    await service.flag_report(report_id=rep.id, user_id="u-2", reason="wrong_info")
    await service.flag_report(report_id=rep.id, user_id="u-3", reason="wrong_info")
    await service.flag_report(report_id=rep.id, user_id="admin-1", reason="abuse")

    await mod_session.refresh(rep)
    assert rep.flag_count == 3
    assert rep.hidden is True

    app.dependency_overrides[get_session_dependency] = lambda: mod_session
    app.dependency_overrides[get_current_user] = lambda: SecurityContext(
        principal_id="admin-1",
        principal_type="user",
        authentication_method="jwt",
        roles=[Role.ADMIN],
    )
    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test"
        ) as client:
            res_queue = await client.get("/api/v1/admin/reports?flagged_only=true")
            assert res_queue.status_code == 200
            items = res_queue.json()["items"]
            assert len(items) == 1
            assert items[0]["id"] == rep.id
            assert items[0]["hidden"] is True
            assert items[0]["flag_count"] == 3

            # Unhide
            res_unhide = await client.patch(
                f"/api/v1/admin/reports/{rep.id}/moderate",
                json={"action": "unhide", "reason": "false_flag"},
            )
            assert res_unhide.status_code == 200
            assert res_unhide.json()["hidden"] is False
            assert res_unhide.json()["status"] == "pending"

            # Verify -> corroborated + trust reward
            res_verify = await client.patch(
                f"/api/v1/admin/reports/{rep.id}/moderate",
                json={"action": "verify"},
            )
            assert res_verify.status_code == 200
            assert res_verify.json()["status"] == "corroborated"
            assert res_verify.json()["hidden"] is False

            # Reject -> rejected + hidden + trust penalty
            res_reject = await client.patch(
                f"/api/v1/admin/reports/{rep.id}/moderate",
                json={"action": "reject", "reason": "hoax"},
            )
            assert res_reject.status_code == 200
            assert res_reject.json()["status"] == "rejected"
            assert res_reject.json()["hidden"] is True

        trust = await repo.get_or_create_trust("u-1")
        assert trust.rejected_count == 1
        assert trust.corroborated_count == 1
        assert trust.score == pytest.approx(0.40)  # 0.50 + 0.05 - 0.15
    finally:
        app.dependency_overrides.clear()
