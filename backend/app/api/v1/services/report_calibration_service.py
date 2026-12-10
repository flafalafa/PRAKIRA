"""Daily calibration observability comparing engine predictions against corroborated citizen reports (R-15).

Read-only observability: logs hit/miss calibration metrics without auto-tuning any model weights.
"""
from __future__ import annotations

import logging
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, Optional

from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.repositories.report_repository import SQLReportRepository

logger = logging.getLogger(__name__)


class ReportCalibrationService:
    """Computes read-only daily calibration metrics from corroborated citizen reports."""

    def __init__(
        self,
        session: AsyncSession,
        repo: Optional[SQLReportRepository] = None,
    ) -> None:
        self._session = session
        self._repo = repo or SQLReportRepository(session)

    async def run_daily_calibration(
        self,
        *,
        now: Optional[datetime] = None,
        window_hours: int = 24,
    ) -> Dict[str, Any]:
        current_time = now or datetime.now(timezone.utc)
        if current_time.tzinfo is None:
            current_time = current_time.replace(tzinfo=timezone.utc)
        since = current_time - timedelta(hours=window_hours)

        reports = await self._repo.find_corroborated_since(since)

        flood_corroborated = 0
        matched_elevated = 0
        missed_by_engine = 0
        per_area: Dict[str, Dict[str, int]] = {}

        for rep in reports:
            area_key = rep.area_id or "unmapped"
            bucket = per_area.setdefault(
                area_key, {"total": 0, "flood": 0, "matched": 0, "missed": 0}
            )
            bucket["total"] += 1

            if int(rep.level_code) >= 2:
                flood_corroborated += 1
                bucket["flood"] += 1
                snapshot = rep.prediction_snapshot or {}
                engine_tier = str(
                    snapshot.get("engine_tier")
                    or snapshot.get("warning_tier")
                    or "RENDAH"
                ).upper()
                if engine_tier in ("WASPADA", "BAHAYA"):
                    matched_elevated += 1
                    bucket["matched"] += 1
                else:
                    missed_by_engine += 1
                    bucket["missed"] += 1

        hit_rate: Optional[float] = (
            round(matched_elevated / flood_corroborated, 4)
            if flood_corroborated > 0
            else None
        )

        metrics = {
            "window_hours": window_hours,
            "generated_at": current_time.isoformat(),
            "total_corroborated": len(reports),
            "flood_corroborated": flood_corroborated,
            "matched_elevated": matched_elevated,
            "missed_by_engine": missed_by_engine,
            "hit_rate": hit_rate,
            "per_area": per_area,
        }
        logger.info("Daily prediction calibration metrics", extra=metrics)
        return metrics
