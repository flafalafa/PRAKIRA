"""Unit tests for O-03 OutdoorReminderModel and SQLOutdoorReminderRepository."""
from datetime import datetime, timedelta, timezone
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.persistence.base import Base
from app.persistence.models.user import UserModel
from app.persistence.repositories.outdoor_reminder_repository import (
    SQLOutdoorReminderRepository,
    round_coord_001,
)


@pytest_asyncio.fixture
async def reminder_session():
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add(
            UserModel(
                id="u-1",
                username="u1",
                email="u1@prakira.id",
                password_hash="h",
            )
        )
        await session.commit()
        yield session
    await engine.dispose()


@pytest.mark.asyncio
async def test_create_reminder_rounds_coords_to_001_deg(
    reminder_session: AsyncSession,
):
    repo = SQLOutdoorReminderRepository(reminder_session)
    target = datetime(2026, 12, 9, 10, 0, tzinfo=timezone.utc)

    rem = await repo.create_reminder(
        user_id="u-1",
        lat=-6.256812,
        lng=106.687199,
        activity_type="commute",
        target_time=target,
        notify_before_minutes=30,
    )
    await reminder_session.commit()

    assert rem.lat_rounded == round_coord_001(-6.256812) == -6.26
    assert rem.lng_rounded == round_coord_001(106.687199) == 106.69
    assert rem.notify_at.replace(tzinfo=timezone.utc) == target - timedelta(minutes=30)
    assert rem.status == "pending"

    due = await repo.find_due_reminders(now=target - timedelta(minutes=29))
    assert len(due) == 1
    assert due[0].id == rem.id

    await repo.mark_sent(rem, rain_risk="LIGHT", sent_at=target - timedelta(minutes=29))
    await reminder_session.commit()
    assert rem.status == "sent"
    assert rem.last_rain_risk == "LIGHT"

    due_after = await repo.find_due_reminders(now=target)
    assert due_after == []
