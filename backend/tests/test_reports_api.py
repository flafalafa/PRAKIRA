"""API tests for R-03 Citizen Flood Reports endpoints."""
from datetime import datetime, timedelta, timezone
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


@pytest_asyncio.fixture
async def reports_session():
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
async def test_reports_rejected_when_flag_disabled(reports_session: AsyncSession):
    async def override_db():
        yield reports_session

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
            resp = await client.get("/api/v1/reports/mine")
            assert resp.status_code == 404
    finally:
        app.dependency_overrides.clear()


@pytest.mark.asyncio
async def test_reports_crud_idempotency_geofence_and_rate_limits(
    reports_session: AsyncSession,
):
    await FeatureFlagService(reports_session).update_flag(
        key="citizen_reports_enabled",
        enabled=True,
        scope_area_id=None,
        config={},
        changed_by="admin-1",
    )

    async def override_db():
        yield reports_session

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
            now_iso = datetime.now(timezone.utc).isoformat()
            payload = {
                "client_report_id": "11111111-1111-1111-1111-111111111111",
                "lat": -6.2712,
                "lng": 106.7019,
                "gps_accuracy_m": 18,
                "location_source": "gps",
                "level_code": 3,
                "trend": "rising",
                "spot_type": "street",
                "observed_at": now_iso,
            }

            # 1. Create report -> 201
            r1 = await client.post("/api/v1/reports", json=payload)
            assert r1.status_code == 201
            rep_id = r1.json()["id"]

            # 2. Idempotent retry -> 200 with same id
            r2 = await client.post("/api/v1/reports", json=payload)
            assert r2.status_code == 200
            assert r2.json()["id"] == rep_id

            # 3. Outside Jabodetabek -> 422 out_of_coverage
            bad_geo = {
                **payload,
                "client_report_id": "22222222-2222-2222-2222-222222222222",
                "lat": -6.9175,
                "lng": 107.6191,
            }
            r_geo = await client.post("/api/v1/reports", json=bad_geo)
            assert r_geo.status_code == 422
            assert r_geo.json()["error_code"] == "out_of_coverage"

            # 4. Too old -> 422 observed_too_old
            old_payload = {
                **payload,
                "client_report_id": "33333333-3333-3333-3333-333333333333",
                "observed_at": (datetime.now(timezone.utc) - timedelta(hours=4)).isoformat(),
            }
            r_old = await client.post("/api/v1/reports", json=old_payload)
            assert r_old.status_code == 422
            assert r_old.json()["error_code"] == "observed_too_old"

            # 5. Same user within 100m & 5m -> 429 rate_limited
            dup_spot = {
                **payload,
                "client_report_id": "44444444-4444-4444-4444-444444444444",
            }
            r_rate = await client.post("/api/v1/reports", json=dup_spot)
            assert r_rate.status_code == 429
            assert r_rate.json()["error_code"] == "rate_limited"

            # 6. Nearby hides exact coords & cannot confirm own
            r_near = await client.get("/api/v1/reports/nearby?lat=-6.2712&lng=106.7019")
            assert r_near.status_code == 200
            item = r_near.json()["items"][0]
            assert (item["lat"], item["lng"]) != (-6.2712, 106.7019)

            r_self_confirm = await client.post(
                f"/api/v1/reports/{rep_id}/confirm",
                json={"kind": "still_there"},
            )
            assert r_self_confirm.status_code == 403

            # 7. Other user confirms once, second confirm -> 409; cannot delete other's -> 403
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="u-2",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.USER],
            )
            r_conf = await client.post(
                f"/api/v1/reports/{rep_id}/confirm",
                json={"kind": "still_there"},
            )
            assert r_conf.status_code == 200
            assert r_conf.json()["confirmations"]["still_there"] == 1

            r_conf_dup = await client.post(
                f"/api/v1/reports/{rep_id}/confirm",
                json={"kind": "still_there"},
            )
            assert r_conf_dup.status_code == 409

            r_del_other = await client.delete(f"/api/v1/reports/{rep_id}")
            assert r_del_other.status_code == 403

            # 8. Area summary works (returns 0 when empty area queried)
            r_sum = await client.get("/api/v1/areas/area-pkp/report-summary")
            assert r_sum.status_code == 200
            assert r_sum.json()["report_count"] == 1

            r_empty = await client.get("/api/v1/areas/area-nonexistent/report-summary")
            assert r_empty.status_code == 200
            assert r_empty.json()["report_count"] == 0

            # 9. Owner deletes report -> 204
            app.dependency_overrides[get_current_user] = lambda: SecurityContext(
                principal_id="u-1",
                principal_type="user",
                authentication_method="jwt",
                roles=[Role.USER],
            )
            r_del = await client.delete(f"/api/v1/reports/{rep_id}")
            assert r_del.status_code == 204
    finally:
        app.dependency_overrides.clear()
