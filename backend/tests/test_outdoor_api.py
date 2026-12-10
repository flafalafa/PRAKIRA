"""API & service tests for Outdoor Activities, Warnings, Rain Window & Reminders (O-04 / O-07)."""
from datetime import datetime, timedelta, timezone
import httpx
import numpy as np
import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user
from app.api.security.roles import Role
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.outdoor_service import OutdoorService
from app.collectors.providers.outdoor.bmkg_nowcast_client import BMKGNowcastClient
from app.collectors.providers.outdoor.frame_store import RadarFrameStore, StoredMosaicFrame
from app.collectors.providers.outdoor.radar_provider import RainViewerRadarProvider
from app.domain.outdoor.geo_tiles import TILE_SIZE, covering_tiles_for_bbox
from app.main import app
from app.persistence.base import Base
from app.persistence.dependency import get_session_dependency
from app.persistence.models.outdoor_reminder import OutdoorReminderModel
from app.persistence.models.user import UserModel


@pytest_asyncio.fixture
async def outdoor_session():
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
                UserModel(id="u-2", username="u2", email="u2@prakira.id", password_hash="h"),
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
async def test_outdoor_endpoints_disabled_by_default_and_reminders_flow(
    outdoor_session: AsyncSession,
):
    current_user = {"id": "u-1", "role": Role.USER}
    app.dependency_overrides[get_session_dependency] = lambda: outdoor_session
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
            # 1. Disabled by default -> 404
            r_act = await client.get("/api/v1/outdoor/activities")
            assert r_act.status_code == 404

            r_rw = await client.get(
                "/api/v1/outdoor/rain-window",
                params={"lat": -6.2568, "lng": 106.6871},
            )
            assert r_rw.status_code == 404

            target = (datetime.now(timezone.utc) + timedelta(hours=2)).isoformat()
            r_rem = await client.post(
                "/api/v1/outdoor/reminders",
                json={
                    "lat": -6.256812,
                    "lng": 106.687199,
                    "activity_type": "run",
                    "target_time": target,
                    "notify_before_minutes": 30,
                },
            )
            assert r_rem.status_code == 404

            # 2. Admin enables outdoor_enabled + outdoor_reminders
            current_user["id"], current_user["role"] = "admin", Role.ADMIN
            assert (
                await client.put(
                    "/api/v1/admin/flags/outdoor_enabled",
                    json={"enabled": True},
                )
            ).status_code == 200
            assert (
                await client.put(
                    "/api/v1/admin/flags/outdoor_reminders",
                    json={"enabled": True},
                )
            ).status_code == 200

            # 3. User fetches activities & creates reminder -> coords rounded to 0.01 deg
            current_user["id"], current_user["role"] = "u-1", Role.USER
            r_acts = await client.get("/api/v1/outdoor/activities")
            assert r_acts.status_code == 200
            keys = [it["key"] for it in r_acts.json()["items"]]
            assert keys == ["run", "walk", "bike", "hike"]

            r_create = await client.post(
                "/api/v1/outdoor/reminders",
                json={
                    "lat": -6.256812,
                    "lng": 106.687199,
                    "activity_type": "run",
                    "target_time": target,
                    "notify_before_minutes": 30,
                },
            )
            assert r_create.status_code == 201
            data = r_create.json()
            assert data["lat_rounded"] == -6.26
            assert data["lng_rounded"] == 106.69
            rem_id = data["id"]

            r_list = await client.get("/api/v1/outdoor/reminders")
            assert r_list.status_code == 200
            assert len(r_list.json()["items"]) == 1

            # 4. Another user cannot cancel u-1's reminder -> 403
            current_user["id"] = "u-2"
            r_forbid = await client.delete(f"/api/v1/outdoor/reminders/{rem_id}")
            assert r_forbid.status_code == 403

            # 5. Owner cancels -> 204
            current_user["id"] = "u-1"
            r_del = await client.delete(f"/api/v1/outdoor/reminders/{rem_id}")
            assert r_del.status_code == 204
    finally:
        app.dependency_overrides.clear()


@pytest.mark.asyncio
async def test_outdoor_rain_window_section_ii6_no_coord_storage(
    outdoor_session: AsyncSession,
):
    now = datetime(2026, 12, 9, 9, 0, tzinfo=timezone.utc)
    tiles = covering_tiles_for_bbox()
    origin_px = (min(t[0] for t in tiles) * TILE_SIZE, min(t[1] for t in tiles) * TILE_SIZE)
    empty_grid = np.zeros((TILE_SIZE, TILE_SIZE * len(tiles)), dtype=np.uint8)
    RadarFrameStore.seed_frames_for_testing(
        [
            StoredMosaicFrame(
                time_utc=now - timedelta(minutes=10),
                classes=empty_grid,
                origin_px=origin_px,
            )
        ]
    )

    def _mock_handler(req: httpx.Request) -> httpx.Response:
        url = str(req.url)
        if "rainviewer.com" in url:
            return httpx.Response(
                200,
                json={
                    "version": "2.0",
                    "generated": 1796810128,
                    "host": "https://tilecache.rainviewer.com",
                    "radar": {
                        "past": [{"time": 1796809800, "path": "/v2/radar/abc"}],
                        "nowcast": [],
                    },
                },
            )
        if "rss.xml" in url:
            return httpx.Response(
                200,
                text="""<?xml version="1.0"?>
                <rss version="2.0"><channel><item>
                <title>Hujan Lebat di Banten</title>
                <link>https://www.bmkg.go.id/alerts/nowcast/id/BTN_alert.xml</link>
                <description>Tangerang Selatan</description>
                </item></channel></rss>""",
            )
        return httpx.Response(
            200,
            text="""<?xml version="1.0"?>
            <alert xmlns="urn:oasis:names:tc:emergency:cap:1.2">
              <identifier>CAP-1</identifier>
              <info>
                <event>Hujan Lebat</event>
                <urgency>Immediate</urgency>
                <severity>Moderate</severity>
                <certainty>Observed</certainty>
                <headline>Peringatan Dini Cuaca</headline>
                <description>Potensi hujan lebat.</description>
                <area>
                  <areaDesc>Banten</areaDesc>
                  <polygon>-6.30,106.60 -6.30,106.75 -6.20,106.75 -6.20,106.60 -6.30,106.60</polygon>
                </area>
              </info>
            </alert>""",
        )

    async with httpx.AsyncClient(transport=httpx.MockTransport(_mock_handler)) as client:
        service = OutdoorService(outdoor_session, http_client=client)
        res = await service.get_rain_window(
            lat=-6.256812,
            lng=106.687199,
            activity="run",
            duration_min=45,
            now=now,
        )

    assert res["status"] == "ok"
    # Official BMKG warning active -> verdict cannot be "go", downgraded to "tight"
    assert res["verdict"] == "tight"
    assert res["official_warning"]["active"] is True
    assert res["official_warning"]["source"] == "BMKG"
    assert len(res["timeline"]) == 7
    assert [pt["t_min"] for pt in res["timeline"]] == [0, 10, 20, 30, 40, 50, 60]
    assert res["source"]["max_zoom"] == 7
    assert "RainViewer" in res["source"]["attribution"]
    assert "tidak_memprediksi_sel_baru" in res["notes"]

    # Verify zero rows persisted in outdoor_reminders when querying rain-window
    rows = (await outdoor_session.execute(select(OutdoorReminderModel))).scalars().all()
    assert rows == []
