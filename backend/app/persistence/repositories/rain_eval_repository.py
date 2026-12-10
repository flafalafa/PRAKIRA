"""Repository for RainForecastEvalModel (O-08)."""
from __future__ import annotations

from datetime import datetime, timezone
from typing import List, Optional

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.models.rain_forecast_eval import RainForecastEvalModel


class SQLRainEvalRepository:
    """Persistence operations for anonymous rain forecast accuracy evaluation."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def insert_if_absent(
        self,
        *,
        point_id: str,
        issued_at: datetime,
        lead_min: int,
        predicted_class: int,
    ) -> Optional[RainForecastEvalModel]:
        issued_utc = (
            issued_at.replace(tzinfo=timezone.utc)
            if issued_at.tzinfo is None
            else issued_at.astimezone(timezone.utc)
        )
        existing = (
            await self._session.execute(
                select(RainForecastEvalModel).where(
                    RainForecastEvalModel.point_id == point_id,
                    RainForecastEvalModel.issued_at == issued_utc,
                    RainForecastEvalModel.lead_min == lead_min,
                )
            )
        ).scalar_one_or_none()
        if existing is not None:
            return None

        row = RainForecastEvalModel(
            point_id=point_id,
            issued_at=issued_utc,
            lead_min=lead_min,
            predicted_class=predicted_class,
        )
        self._session.add(row)
        await self._session.flush()
        return row

    async def find_unobserved_rows(
        self, *, max_issued_before: datetime
    ) -> List[RainForecastEvalModel]:
        stmt = select(RainForecastEvalModel).where(
            RainForecastEvalModel.observed_class.is_(None),
            RainForecastEvalModel.issued_at <= max_issued_before,
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def find_evaluated_since(
        self, since: datetime
    ) -> List[RainForecastEvalModel]:
        stmt = select(RainForecastEvalModel).where(
            RainForecastEvalModel.observed_class.is_not(None),
            RainForecastEvalModel.issued_at >= since,
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def delete_older_than(self, cutoff: datetime) -> int:
        res = await self._session.execute(
            delete(RainForecastEvalModel)
            .where(RainForecastEvalModel.issued_at < cutoff)
            .execution_options(synchronize_session=False)
        )
        await self._session.flush()
        return int(res.rowcount or 0)
