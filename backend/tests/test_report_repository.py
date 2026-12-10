"""Unit tests for R-02 SQLReportRepository and ReportSettings."""
from datetime import datetime, timezone
import pytest
import pytest_asyncio
from pydantic import ValidationError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.schemas.report import ReportCreateRequest
from app.config.report_settings import ReportSettings
from app.persistence.base import Base
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import (
    SQLReportRepository,
    haversine_distance_m,
    parse_wkt_point,
)


@pytest_asyncio.fixture
async def db_session():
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
    await engine.dispose()


def test_report_schema_forbids_extra_fields():
    with pytest.raises(ValidationError):
        ReportCreateRequest(
            client_report_id="11111111-1111-1111-1111-111111111111",
            lat=-6.2568,
            lng=106.6871,
            level_code=3,
            observed_at=datetime.now(timezone.utc),
            unexpected_field="reject",
        )


def test_jabodetabek_geofence():
    cfg = ReportSettings()
    assert cfg.is_in_jabodetabek(-6.2568, 106.6871) is True
    assert cfg.is_in_jabodetabek(-6.9175, 107.6191) is False


@pytest.mark.asyncio
async def test_create_nearby_and_confirm_report(db_session: AsyncSession):
    repo = SQLReportRepository(db_session)
    report = await repo.create_report(
        user_id="u-1",
        client_report_id="11111111-1111-1111-1111-111111111111",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id="kali_serua",
        level_code=3,
        trend="rising",
        spot_type="street",
        observed_at=datetime.now(timezone.utc),
        trust_score=0.6,
        prediction_snapshot={"engine_tier": "WASPADA"},
    )
    await db_session.commit()

    # Public coordinates shifted 50-120 m from actual
    orig_lat, orig_lng = parse_wkt_point(report.location)
    pub_lat, pub_lng = parse_wkt_point(report.location_public)
    shift_m = haversine_distance_m(orig_lat, orig_lng, pub_lat, pub_lng)
    assert 49.0 <= shift_m <= 125.0

    # Nearby query finds the report
    nearby = await repo.find_nearby(lat=-6.2568, lng=106.6871, radius_m=2000)
    assert len(nearby) == 1
    assert nearby[0][0].id == report.id

    # Confirm report
    await repo.add_confirmation(report.id, "u-2", "still_there")
    await db_session.commit()
    still_there, receded = await repo.get_confirmation_counts(report.id)
    assert still_there == 1
    assert receded == 0

    # Area summary
    summary = await repo.get_area_summary("area-pkp")
    assert summary["report_count"] == 1
    assert summary["max_level_code"] == 3
    assert summary["dominant_trend"] == "rising"
