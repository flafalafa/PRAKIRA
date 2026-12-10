"""Unit & API tests for O-08 RainEvalService (POD/FAR/CSI) and /admin/outdoor/eval-summary."""
from datetime import datetime, timedelta, timezone
import numpy as np
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.rain_eval_service import RainEvalService
from app.collectors.providers.outdoor.frame_store import RadarFrameStore, StoredMosaicFrame
from app.domain.outdoor.eval_points import JABODETABEK_EVAL_POINTS
from app.domain.outdoor.geo_tiles import TILE_SIZE, covering_tiles_for_bbox, is_in_jabodetabek
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.rain_forecast_eval import RainForecastEvalModel
from app.persistence.models.user import UserModel


def test_25_reference_points_are_inside_jabodetabek():
    assert len(JABODETABEK_EVAL_POINTS) == 25
    assert any(p.point_id == "pondok_aren" for p in JABODETABEK_EVAL_POINTS)
    assert all(is_in_jabodetabek(p.lat, p.lng) for p in JABODETABEK_EVAL_POINTS)


@pytest_asyncio.fixture
async def eval_session():
    RadarFrameStore.clear()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add_all(
            [
                UserModel(id="u-1", username="u1", email="u1@prakira.id", password_hash="h"),
                UserModel(id="admin", username="admin", email="admin@prakira.id", password_hash="h"),
            ]
        )
        await session.commit()
        yield session

    RadarFrameStore.clear()
    await engine.dispose()


@pytest.mark.asyncio
async def test_eval_cycle_matches_observations_and_purges_old_rows(
    eval_session: AsyncSession,
):
    t0 = datetime(2026, 12, 9, 10, 0, tzinfo=timezone.utc)
    tiles = covering_tiles_for_bbox()
    origin_px = (min(t[0] for t in tiles) * TILE_SIZE, min(t[1] for t in tiles) * TILE_SIZE)
    grid = np.zeros((TILE_SIZE, TILE_SIZE * len(tiles)), dtype=np.uint8)

    # Seed frame at t0
    RadarFrameStore.seed_frames_for_testing(
        [StoredMosaicFrame(time_utc=t0, classes=grid, origin_px=origin_px)]
    )
    service = RainEvalService(eval_session)
    res1 = await service.run_eval_cycle(now=t0 + timedelta(minutes=2))
    assert res1["inserted"] == 150  # 25 points * 6 lead times
    assert res1["matched"] == 0

    # Seed frame at t0 + 10m -> matches all 25 rows with lead_min == 10
    t1 = t0 + timedelta(minutes=10)
    RadarFrameStore.seed_frames_for_testing(
        [
            StoredMosaicFrame(time_utc=t0, classes=grid, origin_px=origin_px),
            StoredMosaicFrame(time_utc=t1, classes=grid, origin_px=origin_px),
        ]
    )
    res2 = await service.run_eval_cycle(now=t1 + timedelta(minutes=2))
    assert res2["matched"] == 25
    assert res2["inserted"] == 150


@pytest.mark.asyncio
async def test_admin_eval_summary_computes_pod_far_csi_and_auth(
    eval_session: AsyncSession,
):
    now = datetime(2026, 12, 10, 8, 0, tzinfo=timezone.utc)
    # Seed synthetic rows for lead_min=10, threshold >= 2:
    # 2 hits (pred>=2, obs>=2), 1 false alarm (pred>=2, obs<2), 1 miss (pred<2, obs>=2)
    # -> POD = 2/3, FAR = 1/3, CSI = 2/4 = 0.5
    eval_session.add_all(
        [
            RainForecastEvalModel(
                point_id="pondok_aren",
                issued_at=now - timedelta(hours=4),
                lead_min=10,
                predicted_class=2,
                observed_class=2,
                observed_at=now - timedelta(hours=3, minutes=50),
            ),
            RainForecastEvalModel(
                point_id="kemang",
                issued_at=now - timedelta(hours=4),
                lead_min=10,
                predicted_class=3,
                observed_class=2,
                observed_at=now - timedelta(hours=3, minutes=50),
            ),
            RainForecastEvalModel(
                point_id="tebet",
                issued_at=now - timedelta(hours=4),
                lead_min=10,
                predicted_class=2,
                observed_class=0,
                observed_at=now - timedelta(hours=3, minutes=50),
            ),
            RainForecastEvalModel(
                point_id="pluit",
                issued_at=now - timedelta(hours=4),
                lead_min=10,
                predicted_class=0,
                observed_class=3,
                observed_at=now - timedelta(hours=3, minutes=50),
            ),
        ]
    )
    await eval_session.commit()

    current_user = {"id": "u-1", "role": Role.USER}
    app.dependency_overrides[get_session_dependency] = lambda: eval_session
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
            r_forbid = await client.get("/api/v1/admin/outdoor/eval-summary")
            assert r_forbid.status_code == 403

            current_user["id"], current_user["role"] = "admin", Role.ADMIN
            r_ok = await client.get("/api/v1/admin/outdoor/eval-summary?days=14")
            assert r_ok.status_code == 200
            body = r_ok.json()
            assert body["reference_point_count"] == 25
            assert body["total_evaluated_rows"] == 4

            lead10 = next(x for x in body["by_lead"] if x["lead_min"] == 10)
            thr2 = next(t for t in lead10["thresholds"] if t["threshold_class"] == 2)
            assert thr2["hits"] == 2
            assert thr2["false_alarms"] == 1
            assert thr2["misses"] == 1
            assert thr2["pod"] == pytest.approx(2 / 3, abs=1e-3)
            assert thr2["far"] == pytest.approx(1 / 3, abs=1e-3)
            assert thr2["csi"] == pytest.approx(0.5, abs=1e-3)
    finally:
        app.dependency_overrides.clear()
