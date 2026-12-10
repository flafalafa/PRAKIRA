"""Unit tests for R-05 ReportTrustService (corroboration, trust/badges, expiration)."""
from datetime import datetime, timedelta, timezone
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.services.report_trust_service import (
    RW_GUARDIAN_BADGE,
    TRUSTED_REPORTER_BADGE,
    ReportTrustService,
)
from app.persistence.base import Base
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import SQLReportRepository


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
                UserModel(
                    id="u-3",
                    username="u3@prakira.id",
                    email="u3@prakira.id",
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
async def test_three_nearby_reports_corroborate_and_reward_trust(db_session: AsyncSession):
    repo = SQLReportRepository(db_session)
    service = ReportTrustService(db_session, repo=repo)
    now = datetime.now(timezone.utc)

    r1 = await repo.create_report(
        user_id="u-1",
        client_report_id="c-1",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="rising",
        spot_type="street",
        observed_at=now - timedelta(minutes=10),
        trust_score=0.5,
    )
    r2 = await repo.create_report(
        user_id="u-2",
        client_report_id="c-2",
        lat=-6.2573,  # ~55 m away
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=3,  # |3 - 2| <= 1
        trend="rising",
        spot_type="street",
        observed_at=now - timedelta(minutes=5),
        trust_score=0.5,
    )
    r3 = await repo.create_report(
        user_id="u-3",
        client_report_id="c-3",
        lat=-6.2568,
        lng=106.6880,  # ~100 m away
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="steady",
        spot_type="yard",
        observed_at=now,
        trust_score=0.5,
    )
    await db_session.commit()

    stats = await service.run_status_cycle(now=now)
    assert stats["corroborated"] == 3

    await db_session.refresh(r1)
    await db_session.refresh(r2)
    await db_session.refresh(r3)
    assert r1.status == "corroborated"
    assert r2.status == "corroborated"
    assert r3.status == "corroborated"

    trust_u1 = await repo.get_or_create_trust("u-1")
    assert trust_u1.score == pytest.approx(0.55)
    assert trust_u1.corroborated_count == 1


@pytest.mark.asyncio
async def test_level_mismatch_or_far_distance_does_not_corroborate(db_session: AsyncSession):
    repo = SQLReportRepository(db_session)
    service = ReportTrustService(db_session, repo=repo)
    now = datetime.now(timezone.utc)

    r1 = await repo.create_report(
        user_id="u-1",
        client_report_id="c-1",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=1,
        trend="steady",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
    )
    # Level diff > 1 (5 vs 1)
    await repo.create_report(
        user_id="u-2",
        client_report_id="c-2",
        lat=-6.2569,
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=5,
        trend="rising",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
    )
    # Distance > 300 m (~1.1 km away)
    await repo.create_report(
        user_id="u-3",
        client_report_id="c-3",
        lat=-6.2668,
        lng=106.6871,
        gps_accuracy_m=15.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=1,
        trend="steady",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
    )
    await db_session.commit()

    stats = await service.run_status_cycle(now=now)
    assert stats["corroborated"] == 0
    await db_session.refresh(r1)
    assert r1.status == "pending"


@pytest.mark.asyncio
async def test_still_there_confirmations_and_badge_progression(db_session: AsyncSession):
    repo = SQLReportRepository(db_session)
    service = ReportTrustService(db_session, repo=repo)
    now = datetime.now(timezone.utc)

    rep = await repo.create_report(
        user_id="u-1",
        client_report_id="c-still",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=3,
        trend="rising",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
    )
    await repo.add_confirmation(rep.id, "u-2", "still_there")
    await repo.add_confirmation(rep.id, "u-3", "still_there")
    await db_session.commit()

    new_status = await service.evaluate_report(rep, now=now)
    assert new_status == "corroborated"

    # Progress u-1 to trusted_reporter (3x) and rw_guardian (10x)
    for _ in range(2):
        await service.record_corroboration("u-1")
    trust = await repo.get_or_create_trust("u-1")
    assert trust.corroborated_count == 3
    assert trust.score == pytest.approx(0.65)
    assert TRUSTED_REPORTER_BADGE in trust.badges

    for _ in range(7):
        await service.record_corroboration("u-1")
    trust = await repo.get_or_create_trust("u-1")
    assert trust.corroborated_count == 10
    assert trust.score == pytest.approx(1.0)
    assert RW_GUARDIAN_BADGE in trust.badges

    # Rejection lowers score by 0.15
    await service.record_rejection("u-1")
    trust = await repo.get_or_create_trust("u-1")
    assert trust.score == pytest.approx(0.85)
    assert trust.rejected_count == 1


@pytest.mark.asyncio
async def test_expiration_after_six_hours_or_receded(db_session: AsyncSession):
    repo = SQLReportRepository(db_session)
    service = ReportTrustService(db_session, repo=repo)
    now = datetime.now(timezone.utc)

    old_report = await repo.create_report(
        user_id="u-1",
        client_report_id="c-old",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="steady",
        spot_type="street",
        observed_at=now - timedelta(hours=6, minutes=1),
        trust_score=0.5,
    )
    receded_report = await repo.create_report(
        user_id="u-1",
        client_report_id="c-rec",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="falling",
        spot_type="street",
        observed_at=now - timedelta(minutes=20),
        trust_score=0.5,
    )
    await repo.add_confirmation(receded_report.id, "u-2", "receded")
    await repo.add_confirmation(receded_report.id, "u-3", "receded")
    await db_session.commit()

    stats = await service.run_status_cycle(now=now)
    assert stats["expired"] == 2

    await db_session.refresh(old_report)
    await db_session.refresh(receded_report)
    assert old_report.status == "expired"
    assert receded_report.status == "expired"
