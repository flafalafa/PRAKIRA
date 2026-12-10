"""Comprehensive unit & contract tests for O-07 Outdoor Rain Window engine & endpoints."""
from datetime import datetime, timedelta, timezone
import httpx
import numpy as np
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.outdoor_service import OutdoorService
from app.collectors.providers.outdoor.bmkg_nowcast_client import BMKGNowcastClient
from app.collectors.providers.outdoor.frame_store import RadarFrameStore, StoredMosaicFrame
from app.collectors.providers.outdoor.radar_provider import RainViewerRadarProvider
from app.domain.outdoor.geo_tiles import TILE_SIZE, covering_tiles_for_bbox, lonlat_to_tile
from app.domain.outdoor.motion import estimate_motion_vector
from app.domain.outdoor.palette import rgba_array_to_classes
from app.domain.outdoor.rain_window import decide_verdict
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.user import UserModel


def test_jabodetabek_tile_math_and_palette_decoding():
    tx, ty = lonlat_to_tile(106.6871, -6.2568, 7)
    assert 101 <= tx < 103
    assert 66 <= ty < 67

    tiles = covering_tiles_for_bbox()
    assert tiles == [(101, 66), (102, 66)]

    rgba = np.zeros((4, 4, 4), dtype=np.uint8)
    rgba[0, 0] = [0, 0, 0, 0]           # transparent -> class 0
    rgba[0, 1] = [120, 210, 255, 200]   # light blue -> class 1
    rgba[0, 2] = [20, 90, 220, 220]     # deep blue -> class 2
    rgba[0, 3] = [240, 190, 30, 230]    # yellow/amber -> class 3
    rgba[1, 0] = [220, 30, 40, 240]     # crimson/red -> class 4
    decoded = rgba_array_to_classes(rgba)
    assert decoded[0, 0] == 0
    assert decoded[0, 1] == 1
    assert decoded[0, 2] == 2
    assert decoded[0, 3] == 3
    assert decoded[1, 0] == 4


def test_synthetic_motion_vector_3px_right_2px_down_and_dry_region():
    # Base grid with > 2% rain pixels
    h, w = 128, 128
    base = np.zeros((h, w), dtype=np.uint8)
    base[20:50, 20:50] = 2  # ~5.5% coverage

    frames = []
    for step in range(5):
        g = np.zeros((h, w), dtype=np.uint8)
        r0 = 20 + step * 2
        c0 = 20 + step * 3
        g[r0 : r0 + 30, c0 : c0 + 30] = 2
        frames.append(g)

    est = estimate_motion_vector(frames)
    assert est.available is True
    assert est.dx_per_10m == pytest.approx(3.0)
    assert est.dy_per_10m == pytest.approx(2.0)
    assert est.consistency == pytest.approx(1.0)

    # Dry region (< 2% rain pixels) -> unavailable motion
    dry_frames = [np.zeros((h, w), dtype=np.uint8) for _ in range(3)]
    dry_est = estimate_motion_vector(dry_frames)
    assert dry_est.available is False


def test_decide_verdict_all_branches():
    assert (
        decide_verdict(
            rain_now=False,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=45,
            buffer_min=10,
            conf_level="tinggi",
            official_warning_active=False,
            status="unavailable",
        )
        == "unavailable"
    )
    assert (
        decide_verdict(
            rain_now=True,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=45,
            buffer_min=10,
            conf_level="tinggi",
            official_warning_active=False,
            status="ok",
        )
        == "raining_now"
    )
    # H = 45 + 10 = 55 <= 60, no rain -> go
    assert (
        decide_verdict(
            rain_now=False,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=45,
            buffer_min=10,
            conf_level="sedang",
            official_warning_active=False,
            status="ok",
        )
        == "go"
    )
    # H = 60 + 10 = 70 > 60 -> tight
    assert (
        decide_verdict(
            rain_now=False,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=60,
            buffer_min=10,
            conf_level="tinggi",
            official_warning_active=False,
            status="ok",
        )
        == "tight"
    )
    # eta_high <= duration_min -> wait
    assert (
        decide_verdict(
            rain_now=False,
            t_first=20,
            eta_low=10,
            eta_high=30,
            duration_min=45,
            buffer_min=10,
            conf_level="tinggi",
            official_warning_active=False,
            status="ok",
        )
        == "wait"
    )
    # Low confidence or active BMKG warning forces go -> tight
    assert (
        decide_verdict(
            rain_now=False,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=30,
            buffer_min=10,
            conf_level="rendah",
            official_warning_active=False,
            status="ok",
        )
        == "tight"
    )
    assert (
        decide_verdict(
            rain_now=False,
            t_first=None,
            eta_low=None,
            eta_high=None,
            duration_min=30,
            buffer_min=10,
            conf_level="tinggi",
            official_warning_active=True,
            status="ok",
        )
        == "tight"
    )


@pytest.mark.asyncio
async def test_frame_store_retains_old_frames_on_download_failure():
    RadarFrameStore.clear()
    now = datetime(2026, 12, 9, 10, 0, tzinfo=timezone.utc)
    tiles = covering_tiles_for_bbox()
    origin_px = (min(t[0] for t in tiles) * TILE_SIZE, min(t[1] for t in tiles) * TILE_SIZE)
    RadarFrameStore.seed_frames_for_testing(
        [
            StoredMosaicFrame(
                time_utc=now - timedelta(minutes=10),
                classes=np.zeros((TILE_SIZE, TILE_SIZE * len(tiles)), dtype=np.uint8),
                origin_px=origin_px,
            )
        ]
    )

    failing_transport = httpx.MockTransport(lambda req: httpx.Response(503))
    async with httpx.AsyncClient(transport=failing_transport) as client:
        stats = await RadarFrameStore.ingest_latest(http_client=client)

    assert stats["frames_stored"] == 1
    assert RadarFrameStore.get_latest_frame() is not None
    RadarFrameStore.clear()


@pytest_asyncio.fixture
async def contract_session():
    FeatureFlagService.invalidate_cache()
    OutdoorService.invalidate_cache()
    RainViewerRadarProvider.invalidate_cache()
    BMKGNowcastClient.invalidate_cache()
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

    FeatureFlagService.invalidate_cache()
    OutdoorService.invalidate_cache()
    RainViewerRadarProvider.invalidate_cache()
    BMKGNowcastClient.invalidate_cache()
    RadarFrameStore.clear()
    await engine.dispose()


@pytest.mark.asyncio
async def test_outdoor_api_unavailable_returns_200_and_enforces_geofence_and_rate_limit(
    contract_session: AsyncSession, monkeypatch
):
    # Prevent live outbound HTTP during offline unit test
    monkeypatch.setattr(
        RainViewerRadarProvider,
        "get_radar_metadata",
        staticmethod(lambda *a, **kw: (_ for _ in ()).throw(RuntimeError("offline"))),
    )
    monkeypatch.setattr(
        BMKGNowcastClient,
        "fetch_active_alerts",
        staticmethod(lambda *a, **kw: (_ for _ in ()).throw(RuntimeError("offline"))),
    )

    await FeatureFlagService(contract_session).update_flag(
        key="outdoor_enabled",
        enabled=True,
        scope_area_id=None,
        config={},
        changed_by="admin",
    )

    app.dependency_overrides[get_session_dependency] = lambda: contract_session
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
            # 1. Out of Jabodetabek -> 422
            r_oob = await client.get(
                "/api/v1/outdoor/rain-window",
                params={"lat": -6.9175, "lng": 107.6191, "activity": "run"},
            )
            assert r_oob.status_code == 422

            # 2. Radar missing -> HTTP 200 with verdict == "unavailable" (never 5xx)
            r_unavail = await client.get(
                "/api/v1/outdoor/rain-window",
                params={"lat": -6.2568, "lng": 106.6871, "activity": "run"},
            )
            assert r_unavail.status_code == 200
            body = r_unavail.json()
            assert body["status"] == "unavailable"
            assert body["verdict"] == "unavailable"

            # 3. 20 req/min rate limit enforcement -> 21st request gets 429
            for _ in range(19):
                r_ok = await client.get(
                    "/api/v1/outdoor/rain-window",
                    params={"lat": -6.2568, "lng": 106.6871, "activity": "run"},
                )
                assert r_ok.status_code == 200

            r_429 = await client.get(
                "/api/v1/outdoor/rain-window",
                params={"lat": -6.2568, "lng": 106.6871, "activity": "run"},
            )
            assert r_429.status_code == 429
    finally:
        app.dependency_overrides.clear()
