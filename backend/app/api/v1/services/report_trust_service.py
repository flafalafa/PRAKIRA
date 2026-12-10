"""Trust scoring, corroboration, and lifecycle expiration for citizen reports (R-05)."""
from __future__ import annotations

import logging
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Optional, Set

from sqlalchemy.ext.asyncio import AsyncSession

from app.config.report_settings import ReportSettings, get_report_settings
from app.persistence.models.flood_report import FloodReportModel, ReporterTrustModel
from app.persistence.repositories.report_repository import (
    SQLReportRepository,
    haversine_distance_m,
    parse_wkt_point,
)

logger = logging.getLogger(__name__)

TRUSTED_REPORTER_BADGE = "trusted_reporter"
RW_GUARDIAN_BADGE = "rw_guardian"


def _ensure_utc(dt: datetime) -> datetime:
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _compute_badges(
    existing_badges: Optional[List[str]],
    corroborated_count: int,
    score: float,
) -> List[str]:
    badges: List[str] = list(existing_badges or [])
    if (
        corroborated_count >= 3
        and score >= 0.65
        and TRUSTED_REPORTER_BADGE not in badges
    ):
        badges.append(TRUSTED_REPORTER_BADGE)
    if (
        corroborated_count >= 10
        and score >= 0.80
        and RW_GUARDIAN_BADGE not in badges
    ):
        badges.append(RW_GUARDIAN_BADGE)
    return badges


class ReportTrustService:
    """Evaluates report corroboration, expiration, and reporter trust/badges."""

    def __init__(
        self,
        session: AsyncSession,
        repo: Optional[SQLReportRepository] = None,
        settings: Optional[ReportSettings] = None,
    ) -> None:
        self._session = session
        self._repo = repo or SQLReportRepository(session)
        self._settings = settings or get_report_settings()

    async def record_corroboration(self, user_id: str) -> ReporterTrustModel:
        """Reward reporter trust (+0.05 up to 1.0) and refresh earned badges."""
        trust = await self._repo.get_or_create_trust(user_id)
        trust.score = min(1.0, round(float(trust.score) + 0.05, 4))
        trust.corroborated_count = int(trust.corroborated_count or 0) + 1
        trust.badges = _compute_badges(
            trust.badges,
            trust.corroborated_count,
            float(trust.score),
        )
        await self._session.flush()
        return trust

    async def record_rejection(self, user_id: str) -> ReporterTrustModel:
        """Penalize reporter trust (-0.15 down to 0.0) when a report is rejected."""
        trust = await self._repo.get_or_create_trust(user_id)
        trust.score = max(0.0, round(float(trust.score) - 0.15, 4))
        trust.rejected_count = int(trust.rejected_count or 0) + 1
        await self._session.flush()
        return trust

    async def evaluate_report(
        self,
        report: FloodReportModel,
        *,
        now: Optional[datetime] = None,
    ) -> str:
        """Evaluate corroboration and expiration for a single report."""
        if report.status not in ("pending", "corroborated"):
            return report.status

        current_time = _ensure_utc(now or datetime.now(timezone.utc))
        confirmations = await self._repo.get_confirmations_for_report(report.id)

        still_there_users: Set[str] = set()
        receded_users: Set[str] = set()
        latest_still_there_at: Optional[datetime] = None

        for conf in confirmations:
            if conf.user_id == report.user_id:
                continue
            if conf.kind == "receded":
                receded_users.add(conf.user_id)
            elif conf.kind == "still_there":
                still_there_users.add(conf.user_id)
                if conf.created_at is not None:
                    conf_ts = _ensure_utc(conf.created_at)
                    if latest_still_there_at is None or conf_ts > latest_still_there_at:
                        latest_still_there_at = conf_ts

        # 1. Receded consensus expires active report
        if len(receded_users) >= self._settings.receded_expire_confirmations:
            report.status = "expired"
            await self._session.flush()
            return report.status

        # 2. Inactivity expiration (6h since observed_at or last still_there confirmation)
        observed_utc = _ensure_utc(report.observed_at)
        last_activity = (
            max(observed_utc, latest_still_there_at)
            if latest_still_there_at is not None
            else observed_utc
        )
        if current_time - last_activity >= timedelta(
            hours=self._settings.expire_after_hours
        ):
            report.status = "expired"
            await self._session.flush()
            return report.status

        # 3. Corroboration of pending visible report
        if report.status == "pending" and not report.hidden:
            supporters: Set[str] = set(still_there_users)
            rep_lat, rep_lng = parse_wkt_point(report.location)
            candidates = await self._repo.find_corroboration_candidates(
                observed_at=observed_utc,
                window_minutes=self._settings.corroboration_window_minutes,
            )
            for cand in candidates:
                if cand.id == report.id or cand.user_id == report.user_id:
                    continue
                if abs(int(cand.level_code) - int(report.level_code)) > 1:
                    continue
                cand_lat, cand_lng = parse_wkt_point(cand.location)
                dist = haversine_distance_m(rep_lat, rep_lng, cand_lat, cand_lng)
                if dist <= self._settings.corroboration_radius_m:
                    supporters.add(cand.user_id)

            if len(supporters) >= self._settings.corroboration_min_supporters:
                report.status = "corroborated"
                await self.record_corroboration(report.user_id)
                await self._session.flush()

        return report.status

    async def run_status_cycle(
        self, *, now: Optional[datetime] = None
    ) -> Dict[str, int]:
        """Batch-evaluate all active pending/corroborated reports."""
        current_time = _ensure_utc(now or datetime.now(timezone.utc))
        active_reports = await self._repo.find_active_reports_for_evaluation()

        corroborated_transitions = 0
        expired_transitions = 0
        affected_areas: Set[str] = set()

        for report in active_reports:
            previous_status = report.status
            new_status = await self.evaluate_report(report, now=current_time)
            if new_status != previous_status:
                if new_status == "corroborated":
                    corroborated_transitions += 1
                elif new_status == "expired":
                    expired_transitions += 1
                if report.area_id:
                    affected_areas.add(report.area_id)

        await self._session.commit()

        if affected_areas:
            from app.api.v1.services.report_service import ReportService

            for area_id in affected_areas:
                ReportService.invalidate_summary_cache(area_id)

        logger.info(
            "Report status cycle finished",
            extra={
                "evaluated": len(active_reports),
                "corroborated": corroborated_transitions,
                "expired": expired_transitions,
            },
        )
        return {
            "evaluated": len(active_reports),
            "corroborated": corroborated_transitions,
            "expired": expired_transitions,
        }

    async def cleanup_expired_photos(
        self, *, now: Optional[datetime] = None
    ) -> int:
        """Delete report photos older than photo_retention_days (default 90 days)."""
        from app.infrastructure.storage.photo_storage import PhotoStorageService

        current_time = _ensure_utc(now or datetime.now(timezone.utc))
        cutoff = current_time - timedelta(days=self._settings.photo_retention_days)
        expired_photos = await self._repo.find_expired_photos(cutoff)
        if not expired_photos:
            return 0

        storage = PhotoStorageService(self._settings)
        deleted_count = 0
        for photo in expired_photos:
            storage.delete_file_safe(photo.storage_path)
            await self._repo.delete_photo_record(photo)
            deleted_count += 1

        await self._session.commit()
        logger.info(
            "Expired report photos cleaned up",
            extra={"deleted_count": deleted_count, "cutoff": cutoff.isoformat()},
        )
        return deleted_count
