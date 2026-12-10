"""Unit tests for O-05/O-07 dispatch_due_reminders (verdict gating, non-emergency push, expiration)."""
from datetime import datetime, timedelta, timezone
import uuid
import httpx
import numpy as np
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.services.outdoor_service import OutdoorService
from app.collectors.providers.outdoor.bmkg_nowcast_client import BMKGNowcastClient
from app.collectors.providers.outdoor.frame_store import RadarFrameStore, StoredMosaicFrame
from app.collectors.providers.outdoor.radar_provider import RainViewerRadarProvider
from app.core.exceptions import AppException
from app.domain.entities.device_token import DevicePlatform
from app.domain.outdoor.geo_tiles import TILE_SIZE, covering_tiles_for_bbox, lonlat_to_global_px
from app.persistence.base import Base
from app.persistence.models.device_token import DeviceTokenModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.outdoor_reminder_repository import (
    SQLOutdoorReminderRepository,
)


class _StubFCMClient:
    def __init__(self) -> None:
        self.sent_payloads = []

    async def send(self, payload):
        self.sent_payloads.append(payload)
        return "mock-id"


@pytest_asyncio.fixture
async def job_session():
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
                DeviceTokenModel(
                    id=uuid.uuid4(),
                    user_id="u-1",
                    token="fcm-token-u1",
                    platform=DevicePlatform.ANDROID,
                    is_active=True,
                    last_seen_at=datetime.now(timezone.utc),
                ),
            ]
        )
        await session.commit()
        yield session

    OutdoorService.invalidate_cache()
    RainViewerRadarProvider.invalidate_cache()
    BMKGNowcastClient.invalidate_cache()
    RadarFrameStore.clear()
    await engine.dispose()


@pytest.mark.asyncio
async def test_dispatch_due_reminders_sends_non_emergency_push_and_expires_stale(
    job_session: AsyncSession,
):
    repo = SQLOutdoorReminderRepository(job_session)
    now = datetime(2026, 12, 9, 10, 0, tzinfo=timezone.utc)

    # Seed radar mosaic with heavy rain right over (-6.26, 106.69) -> verdict == "raining_now"
    tiles = covering_tiles_for_bbox()
    origin_px = (min(t[0] for t in tiles) * TILE_SIZE, min(t[1] for t in tiles) * TILE_SIZE)
    gx, gy = lonlat_to_global_px(106.69, -6.26)
    col = int(round(gx - origin_px[0]))
    row = int(round(gy - origin_px[1]))
    rain_grid = np.zeros((TILE_SIZE, TILE_SIZE * len(tiles)), dtype=np.uint8)
    rain_grid[max(0, row - 5) : row + 6, max(0, col - 5) : col + 6] = 3

    RadarFrameStore.seed_frames_for_testing(
        [
            StoredMosaicFrame(
                time_utc=now - timedelta(minutes=5),
                classes=rain_grid,
                origin_px=origin_px,
            )
        ]
    )

    due_rem = await repo.create_reminder(
        user_id="u-1",
        lat=-6.2568,
        lng=106.6871,
        activity_type="run",
        target_time=now + timedelta(minutes=20),
        notify_before_minutes=30,
    )
    stale_rem = await repo.create_reminder(
        user_id="u-1",
        lat=-6.2568,
        lng=106.6871,
        activity_type="walk",
        target_time=now - timedelta(minutes=45),
        notify_before_minutes=30,
    )
    future_rem = await repo.create_reminder(
        user_id="u-1",
        lat=-6.2568,
        lng=106.6871,
        activity_type="hike",
        target_time=now + timedelta(hours=3),
        notify_before_minutes=30,
    )
    await job_session.commit()

    def _handler(req: httpx.Request) -> httpx.Response:
        if "rss.xml" in str(req.url):
            return httpx.Response(200, text="<?xml version='1.0'?><rss><channel></channel></rss>")
        return httpx.Response(
            200,
            json={"host": "https://tilecache.rainviewer.com", "radar": {"past": []}},
        )

    fcm = _StubFCMClient()
    async with httpx.AsyncClient(transport=httpx.MockTransport(_handler)) as http_client:
        stats = await OutdoorService(
            job_session, http_client=http_client
        ).dispatch_due_reminders(now=now, fcm_client=fcm)

    assert stats == {"checked": 2, "sent": 1, "expired": 1, "skipped_go": 0, "purged": 0}
    assert len(fcm.sent_payloads) == 1
    payload = fcm.sent_payloads[0]
    assert payload["token"] == "fcm-token-u1"
    assert payload["data"]["type"] == "outdoor_reminder"
    assert payload["data"]["channel_id"] == "outdoor_rain"
    assert payload["data"]["alert_level"] == "INFO"
    assert payload["data"]["verdict"] == "raining_now"

    await job_session.refresh(due_rem)
    await job_session.refresh(stale_rem)
    await job_session.refresh(future_rem)
    assert due_rem.status == "sent"
    assert due_rem.last_rain_risk == "RAINING_NOW"
    assert stale_rem.status == "expired"
    assert future_rem.status == "pending"

    # 2h after target_time -> stale_rem (45m + 1h40m = 2h25m after target) is purged!
    later = now + timedelta(hours=1, minutes=40)
    stats_later = await OutdoorService(job_session).dispatch_due_reminders(
        now=later, fcm_client=fcm
    )
    assert stats_later["purged"] >= 1


@pytest.mark.asyncio
async def test_max_3_reminders_per_user_per_day(job_session: AsyncSession):
    service = OutdoorService(job_session)
    target = datetime.now(timezone.utc) + timedelta(hours=3)
    for _ in range(3):
        await service.create_reminder(
            user_id="u-1",
            lat=-6.2568,
            lng=106.6871,
            activity_type="run",
            target_time=target,
            notify_before_minutes=30,
        )
    with pytest.raises(AppException) as exc:
        await service.create_reminder(
            user_id="u-1",
            lat=-6.2568,
            lng=106.6871,
            activity_type="walk",
            target_time=target,
            notify_before_minutes=30,
        )
    assert exc.value.status_code == 429
    assert exc.value.error_code == "reminder_daily_limit"
