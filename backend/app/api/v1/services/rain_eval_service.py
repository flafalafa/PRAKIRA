"""Automated accuracy evaluation service (POD/FAR/CSI) over 25 fixed Jabodetabek points (O-08)."""
from __future__ import annotations

import logging
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Sequence

from sqlalchemy.ext.asyncio import AsyncSession

from app.collectors.providers.outdoor.frame_store import RadarFrameStore
from app.domain.outdoor.activities import ACTIVITY_PROFILES
from app.domain.outdoor.eval_points import JABODETABEK_EVAL_POINTS
from app.domain.outdoor.geo_tiles import RADAR_ZOOM, lonlat_to_global_px
from app.domain.outdoor.rain_window import _sample_max_3x3, evaluate_rain_window_from_mosaic
from app.persistence.models.rain_forecast_eval import RainForecastEvalModel
from app.persistence.repositories.rain_eval_repository import SQLRainEvalRepository

logger = logging.getLogger(__name__)

LEAD_TIMES_MIN = (10, 20, 30, 40, 50, 60)
EVAL_THRESHOLDS = (1, 2, 3)
RETENTION_DAYS = 180


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def compute_contingency_metrics(
    rows: Sequence[RainForecastEvalModel],
    *,
    threshold: int,
) -> Dict[str, Any]:
    """Compute POD, FAR, and CSI for `predicted_class >= threshold` vs `observed_class >= threshold`."""
    hits = 0
    false_alarms = 0
    misses = 0
    correct_negatives = 0

    for r in rows:
        if r.observed_class is None:
            continue
        pred = int(r.predicted_class) >= threshold
        obs = int(r.observed_class) >= threshold
        if pred and obs:
            hits += 1
        elif pred and not obs:
            false_alarms += 1
        elif not pred and obs:
            misses += 1
        else:
            correct_negatives += 1

    pod = round(hits / (hits + misses), 4) if (hits + misses) > 0 else None
    far = round(false_alarms / (hits + false_alarms), 4) if (hits + false_alarms) > 0 else None
    csi = (
        round(hits / (hits + false_alarms + misses), 4)
        if (hits + false_alarms + misses) > 0
        else None
    )
    return {
        "threshold_class": threshold,
        "sample_count": hits + false_alarms + misses + correct_negatives,
        "hits": hits,
        "false_alarms": false_alarms,
        "misses": misses,
        "pod": pod,
        "far": far,
        "csi": csi,
    }


class RainEvalService:
    """Runs periodic reference-point evaluations and builds admin POD/FAR/CSI summaries."""

    def __init__(
        self,
        session: AsyncSession,
        repo: Optional[SQLRainEvalRepository] = None,
    ) -> None:
        self._session = session
        self._repo = repo or SQLRainEvalRepository(session)
        self._point_map = {p.point_id: p for p in JABODETABEK_EVAL_POINTS}

    async def run_eval_cycle(
        self, *, now: Optional[datetime] = None
    ) -> Dict[str, int]:
        current = _ensure_utc(now or datetime.now(timezone.utc))
        latest = RadarFrameStore.get_latest_frame()
        if latest is None:
            return {"inserted": 0, "matched": 0, "purged": 0}

        frame_time = _ensure_utc(latest.time_utc)
        age_min = max(0, int((current - frame_time).total_seconds() // 60))
        if age_min > 40:
            return {"inserted": 0, "matched": 0, "purged": 0}

        # 1. Backfill observed_class on due pending rows using latest radar mosaic
        matched_count = 0
        pending = await self._repo.find_unobserved_rows(
            max_issued_before=frame_time - timedelta(minutes=5)
        )
        for row in pending:
            target_time = _ensure_utc(row.issued_at) + timedelta(minutes=int(row.lead_min))
            if abs((frame_time - target_time).total_seconds()) <= 300:
                ref = self._point_map.get(row.point_id)
                if ref is None:
                    continue
                gx, gy = lonlat_to_global_px(ref.lng, ref.lat, z=RADAR_ZOOM)
                obs_cls, _ = _sample_max_3x3(
                    latest.classes,
                    gy - latest.origin_px[1],
                    gx - latest.origin_px[0],
                )
                row.observed_class = obs_cls
                row.observed_at = frame_time
                matched_count += 1

        # 2. Record new forecast rows for all 25 fixed reference points (leads 10..60m)
        inserted_count = 0
        motion = RadarFrameStore.get_motion()
        profile = ACTIVITY_PROFILES["run"]

        for ref in JABODETABEK_EVAL_POINTS:
            eval_res = evaluate_rain_window_from_mosaic(
                lat=ref.lat,
                lng=ref.lng,
                profile=profile,
                duration_min=60,
                latest_classes=latest.classes,
                origin_px=latest.origin_px,
                data_age_min=age_min,
                motion=motion,
                official_warning_active=False,
            )
            by_t = {pt["t_min"]: int(pt["class"]) for pt in eval_res["timeline"]}
            for lead in LEAD_TIMES_MIN:
                created = await self._repo.insert_if_absent(
                    point_id=ref.point_id,
                    issued_at=frame_time,
                    lead_min=lead,
                    predicted_class=by_t.get(lead, 0),
                )
                if created is not None:
                    inserted_count += 1

        # 3. Retention cleanup (> 180 days)
        purged_count = await self._repo.delete_older_than(
            current - timedelta(days=RETENTION_DAYS)
        )

        await self._session.commit()
        logger.info(
            "Rain eval cycle complete",
            extra={
                "inserted": inserted_count,
                "matched": matched_count,
                "purged": purged_count,
            },
        )
        return {
            "inserted": inserted_count,
            "matched": matched_count,
            "purged": purged_count,
        }

    async def get_eval_summary(
        self, *, days: int = 14, now: Optional[datetime] = None
    ) -> Dict[str, Any]:
        current = _ensure_utc(now or datetime.now(timezone.utc))
        since = current - timedelta(days=days)
        rows = await self._repo.find_evaluated_since(since)

        by_lead: List[Dict[str, Any]] = []
        for lead in LEAD_TIMES_MIN:
            lead_rows = [r for r in rows if int(r.lead_min) == lead]
            thresholds = [
                compute_contingency_metrics(lead_rows, threshold=thr)
                for thr in EVAL_THRESHOLDS
            ]
            by_lead.append(
                {
                    "lead_min": lead,
                    "thresholds": thresholds,
                }
            )

        return {
            "days": days,
            "reference_point_count": len(JABODETABEK_EVAL_POINTS),
            "total_evaluated_rows": len(rows),
            "by_lead": by_lead,
            "generated_at": current,
        }
