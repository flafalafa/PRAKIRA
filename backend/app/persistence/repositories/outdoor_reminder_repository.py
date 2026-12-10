"""SQLAlchemy repository for Outdoor Rain Window reminders (O-03)."""
from __future__ import annotations

from datetime import datetime, timedelta, timezone
from typing import List, Optional

from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.models.outdoor_reminder import OutdoorReminderModel


def round_coord_001(value: float) -> float:
    """Round coordinate strictly to 0.01 degrees (~1.1 km) for data minimization."""
    return round(float(value), 2)


class SQLOutdoorReminderRepository:
    """Data-access layer for scheduled outdoor_reminders."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_reminder(
        self,
        *,
        user_id: str,
        lat: float,
        lng: float,
        activity_type: str,
        target_time: datetime,
        notify_before_minutes: int = 30,
    ) -> OutdoorReminderModel:
        target_utc = (
            target_time.replace(tzinfo=timezone.utc)
            if target_time.tzinfo is None
            else target_time.astimezone(timezone.utc)
        )
        notify_at = target_utc - timedelta(minutes=notify_before_minutes)

        reminder = OutdoorReminderModel(
            user_id=user_id,
            lat_rounded=round_coord_001(lat),
            lng_rounded=round_coord_001(lng),
            activity_type=activity_type,
            target_time=target_utc,
            notify_before_minutes=notify_before_minutes,
            notify_at=notify_at,
            status="pending",
        )
        self._session.add(reminder)
        await self._session.flush()
        return reminder

    async def get_by_id(self, reminder_id: str) -> Optional[OutdoorReminderModel]:
        result = await self._session.execute(
            select(OutdoorReminderModel).where(OutdoorReminderModel.id == reminder_id)
        )
        return result.scalar_one_or_none()

    async def find_by_user(
        self, user_id: str, limit: int = 50
    ) -> List[OutdoorReminderModel]:
        stmt = (
            select(OutdoorReminderModel)
            .where(OutdoorReminderModel.user_id == user_id)
            .order_by(OutdoorReminderModel.target_time.asc())
            .limit(limit)
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def find_due_reminders(
        self, *, now: Optional[datetime] = None
    ) -> List[OutdoorReminderModel]:
        current = now or datetime.now(timezone.utc)
        if current.tzinfo is None:
            current = current.replace(tzinfo=timezone.utc)
        stmt = select(OutdoorReminderModel).where(
            OutdoorReminderModel.status == "pending",
            OutdoorReminderModel.notify_at <= current,
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def cancel_reminder(self, reminder: OutdoorReminderModel) -> None:
        reminder.status = "cancelled"
        await self._session.flush()

    async def mark_sent(
        self,
        reminder: OutdoorReminderModel,
        *,
        rain_risk: str,
        sent_at: datetime,
    ) -> None:
        reminder.status = "sent"
        reminder.last_rain_risk = rain_risk
        reminder.sent_at = sent_at
        await self._session.flush()

    async def mark_expired(self, reminder: OutdoorReminderModel) -> None:
        reminder.status = "expired"
        await self._session.flush()

    async def count_user_reminders_since(
        self, user_id: str, since: datetime
    ) -> int:
        res = await self._session.execute(
            select(func.count(OutdoorReminderModel.id)).where(
                OutdoorReminderModel.user_id == user_id,
                OutdoorReminderModel.created_at >= since,
            )
        )
        return int(res.scalar_one() or 0)

    async def delete_older_than_target(self, cutoff: datetime) -> int:
        """Remove reminders whose target_time (start_at) is older than cutoff."""
        res = await self._session.execute(
            delete(OutdoorReminderModel)
            .where(OutdoorReminderModel.target_time < cutoff)
            .execution_options(synchronize_session=False)
        )
        await self._session.flush()
        return int(res.rowcount or 0)
