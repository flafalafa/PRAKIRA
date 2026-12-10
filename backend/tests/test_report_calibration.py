"""Unit tests for R-15 ReportCalibrationService (daily read-only calibration metrics)."""
from datetime import datetime, timedelta, timezone
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.services.report_calibration_service import ReportCalibrationService
from app.persistence.base import Base
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import SQLReportRepository


@pytest_asyncio.fixture
async def cal_session():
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
    await engine.dispose()


@pytest.mark.asyncio
async def test_daily_calibration_computes_hits_and_misses(cal_session: AsyncSession):
    repo = SQLReportRepository(cal_session)
    now = datetime.now(timezone.utc)

    # 1. Corroborated flood report matched by WASPADA snapshot -> HIT
    r_hit = await repo.create_report(
        user_id="u-1",
        client_report_id="c-hit",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=3,
        trend="rising",
        spot_type="street",
        observed_at=now - timedelta(hours=2),
        trust_score=0.5,
        prediction_snapshot={"warning_tier": "WASPADA"},
    )
    r_hit.status = "corroborated"

    # 2. Corroborated flood report missed by RENDAH snapshot -> MISS
    r_miss = await repo.create_report(
        user_id="u-1",
        client_report_id="c-miss",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="steady",
        spot_type="street",
        observed_at=now - timedelta(hours=1),
        trust_score=0.5,
        prediction_snapshot={"warning_tier": "RENDAH"},
    )
    r_miss.status = "corroborated"

    # 3. Corroborated dry report (level 0) -> counted in total, excluded from flood_corroborated
    r_dry = await repo.create_report(
        user_id="u-1",
        client_report_id="c-dry",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=0,
        trend="falling",
        spot_type="street",
        observed_at=now - timedelta(minutes=30),
        trust_score=0.5,
        prediction_snapshot={"warning_tier": "RENDAH"},
    )
    r_dry.status = "corroborated"

    # 4. Pending report -> ignored
    await repo.create_report(
        user_id="u-1",
        client_report_id="c-pend",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=4,
        trend="rising",
        spot_type="street",
        observed_at=now - timedelta(minutes=15),
        trust_score=0.5,
        prediction_snapshot={"warning_tier": "RENDAH"},
    )
    await cal_session.commit()

    metrics = await ReportCalibrationService(cal_session, repo=repo).run_daily_calibration(
        now=now
    )
    assert metrics["total_corroborated"] == 3
    assert metrics["flood_corroborated"] == 2
    assert metrics["matched_elevated"] == 1
    assert metrics["missed_by_engine"] == 1
    assert metrics["hit_rate"] == pytest.approx(0.5)
    assert metrics["per_area"]["area-pkp"] == {
        "total": 3,
        "flood": 2,
        "matched": 1,
        "missed": 1,
    }
