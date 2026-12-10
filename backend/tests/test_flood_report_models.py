"""Schema and constraint tests for R-01 Flood Report ORM models."""
from datetime import datetime, timezone
import pytest
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.persistence.base import Base
from app.persistence.models.flood_report import (
    FloodReportModel,
    ReportConfirmationModel,
    ReportFlagModel,
    ReportPhotoModel,
    ReporterTrustModel,
)
from app.persistence.models.user import UserModel


@pytest.mark.asyncio
async def test_flood_report_tables_and_constraints():
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    session_factory = async_sessionmaker(
        engine, class_=AsyncSession, expire_on_commit=False
    )
    async with session_factory() as session:
        user = UserModel(
            id="user-r01",
            username="warga1@prakira.id",
            email="warga1@prakira.id",
            password_hash="hashed",
        )
        session.add(user)
        await session.flush()

        report = FloodReportModel(
            id="rep-1",
            user_id="user-r01",
            client_report_id="client-1",
            location="POINT(106.7019 -6.2712)",
            location_public="POINT(106.7024 -6.2709)",
            gps_accuracy_m=15.0,
            location_source="gps",
            level_code=3,
            level_cm_mid=40,
            trend="rising",
            spot_type="street",
            observed_at=datetime.now(timezone.utc),
        )
        session.add(report)
        session.add(
            ReporterTrustModel(user_id="user-r01")
        )
        await session.commit()

        # Verify unique constraint (user_id, client_report_id)
        dup = FloodReportModel(
            id="rep-2",
            user_id="user-r01",
            client_report_id="client-1",
            location="POINT(106.7019 -6.2712)",
            location_public="POINT(106.7024 -6.2709)",
            level_code=3,
            level_cm_mid=40,
            trend="steady",
            spot_type="street",
            observed_at=datetime.now(timezone.utc),
        )
        session.add(dup)
        with pytest.raises(IntegrityError):
            await session.commit()
        await session.rollback()

        # Verify level_code CHECK constraint (0..5)
        bad_level = FloodReportModel(
            id="rep-3",
            user_id="user-r01",
            client_report_id="client-2",
            location="POINT(106.7019 -6.2712)",
            location_public="POINT(106.7024 -6.2709)",
            level_code=7,
            level_cm_mid=40,
            trend="steady",
            spot_type="street",
            observed_at=datetime.now(timezone.utc),
        )
        session.add(bad_level)
        with pytest.raises(IntegrityError):
            await session.commit()
        await session.rollback()

    await engine.dispose()
