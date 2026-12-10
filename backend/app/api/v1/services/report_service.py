"""Application Service for Citizen Flood Reports (R-03)."""
import time
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config.report_settings import LEVEL_MAPPING, ReportSettings, get_report_settings
from app.core.exceptions import AppException
from app.core.logger import get_logger
from app.infrastructure.storage.photo_storage import PhotoStorageService
from app.persistence.models.area import AreaModel
from app.persistence.models.flood_report import FloodReportModel
from app.persistence.repositories.report_repository import (
    SQLReportRepository,
    haversine_distance_m,
    parse_wkt_point,
)

logger = get_logger(__name__)


class ReportService:
    """Handles validation, idempotency, privacy, confirmations, flags, and summary."""

    SUMMARY_CACHE_TTL_S: float = 60.0
    _summary_cache: Dict[str, Tuple[float, Dict[str, Any]]] = {}

    def __init__(
        self,
        session: AsyncSession,
        settings: Optional[ReportSettings] = None,
    ):
        self._session = session
        self._repo = SQLReportRepository(session)
        self._settings = settings or get_report_settings()

    @classmethod
    def invalidate_summary_cache(cls, area_id: Optional[str] = None) -> None:
        if area_id is None:
            cls._summary_cache.clear()
        else:
            cls._summary_cache.pop(area_id, None)

    async def _find_nearest_area_id(self, lat: float, lng: float) -> Optional[str]:
        rows = (await self._session.execute(select(AreaModel))).scalars().all()
        nearest_id: Optional[str] = None
        min_dist: Optional[float] = None
        for area in rows:
            dist = haversine_distance_m(lat, lng, area.latitude, area.longitude)
            if min_dist is None or dist < min_dist:
                min_dist = dist
                nearest_id = area.id
        return nearest_id

    async def _nearby_summary_1km_2h(
        self, lat: float, lng: float
    ) -> Tuple[int, Optional[int]]:
        nearby = await self._repo.find_nearby(
            lat=lat, lng=lng, radius_m=1000, since_hours=2, limit=100
        )
        if not nearby:
            return 0, None
        max_lvl = max(item[0].level_code for item in nearby)
        return len(nearby), max_lvl

    async def create_report(
        self,
        *,
        user_id: str,
        client_report_id: str,
        lat: float,
        lng: float,
        gps_accuracy_m: Optional[float],
        location_source: str,
        level_code: int,
        trend: str,
        spot_type: str,
        observed_at: datetime,
        weather_station_penalty: float = 0.0,
        prediction_snapshot: Optional[Dict[str, Any]] = None,
    ) -> Tuple[bool, FloodReportModel, int, Optional[int]]:
        """Create a report or return existing one on idempotent retry.

        Returns (created_new, report, nearby_count_2h, nearby_max_level_2h).
        """
        existing = await self._repo.get_by_client_report_id(user_id, client_report_id)
        if existing is not None:
            cnt, max_lvl = await self._nearby_summary_1km_2h(lat, lng)
            return False, existing, cnt, max_lvl

        if not self._settings.is_in_jabodetabek(lat, lng):
            raise AppException(
                error_code="out_of_coverage",
                message="Lokasi laporan berada di luar wilayah Jabodetabek.",
                status_code=422,
            )

        now = datetime.now(timezone.utc)
        obs_utc = (
            observed_at.replace(tzinfo=timezone.utc)
            if observed_at.tzinfo is None
            else observed_at.astimezone(timezone.utc)
        )
        if obs_utc < now - timedelta(hours=self._settings.max_observed_age_hours):
            raise AppException(
                error_code="observed_too_old",
                message="Waktu pengamatan lebih dari 3 jam yang lalu.",
                status_code=422,
            )
        if obs_utc > now + timedelta(minutes=self._settings.max_observed_future_minutes):
            raise AppException(
                error_code="observed_in_future",
                message="Waktu pengamatan tidak boleh di masa depan.",
                status_code=422,
            )

        # Rate limit 1: max 6 reports/hour per user
        hour_ago = now - timedelta(hours=1)
        if (
            await self._repo.count_user_reports_since(user_id, hour_ago)
            >= self._settings.max_reports_per_hour
        ):
            raise AppException(
                error_code="rate_limited",
                message="Batas maksimal laporan per jam tercapai.",
                status_code=429,
            )

        # Rate limit 2: max 1 report per 5 min within 100 m for same user
        min5_ago = now - timedelta(minutes=self._settings.min_interval_same_user_minutes)
        recent_user_reports = await self._repo.find_user_reports_since(user_id, min5_ago)
        for prev in recent_user_reports:
            prev_lat, prev_lng = parse_wkt_point(prev.location)
            if (
                haversine_distance_m(lat, lng, prev_lat, prev_lng)
                <= self._settings.min_distance_same_user_m
            ):
                raise AppException(
                    error_code="rate_limited",
                    message="Tunggu beberapa menit sebelum mengirim laporan baru di titik yang sama.",
                    status_code=429,
                )

        # Initial trust score (Lampiran A3.3)
        trust_row = await self._repo.get_or_create_trust(user_id)
        trust_score = float(trust_row.score if trust_row.score is not None else 0.5)
        if gps_accuracy_m is not None and gps_accuracy_m <= 30.0:
            trust_score += 0.10
        if gps_accuracy_m is not None and gps_accuracy_m > 100.0:
            trust_score -= 0.10
        if location_source == "manual":
            trust_score -= 0.10
        trust_score += weather_station_penalty
        trust_score = max(0.0, min(1.0, round(trust_score, 4)))

        area_id = await self._find_nearest_area_id(lat, lng)

        report = await self._repo.create_report(
            user_id=user_id,
            client_report_id=client_report_id,
            lat=lat,
            lng=lng,
            gps_accuracy_m=gps_accuracy_m,
            location_source=location_source,
            area_id=area_id,
            nearest_river_id=None,
            level_code=level_code,
            trend=trend,
            spot_type=spot_type,
            observed_at=obs_utc,
            trust_score=trust_score,
            prediction_snapshot=prediction_snapshot,
        )
        await self._session.commit()
        if area_id:
            self.invalidate_summary_cache(area_id)

        logger.info(
            "Citizen report created",
            extra={
                "user_id": user_id,
                "report_id": report.id,
                "level_code": level_code,
                "lat_2dp": round(lat, 2),
                "lng_2dp": round(lng, 2),
            },
        )
        cnt, max_lvl = await self._nearby_summary_1km_2h(lat, lng)
        return True, report, cnt, max_lvl

    async def get_nearby(
        self,
        *,
        lat: float,
        lng: float,
        radius_m: int,
        since_hours: int,
        limit: int,
        current_user_id: str,
    ) -> List[Dict[str, Any]]:
        matches = await self._repo.find_nearby(
            lat=lat,
            lng=lng,
            radius_m=radius_m,
            since_hours=since_hours,
            limit=limit,
        )
        items: List[Dict[str, Any]] = []
        for rep, pub_lat, pub_lng, dist in matches:
            still_there, receded = await self._repo.get_confirmation_counts(rep.id)
            label, _ = LEVEL_MAPPING[rep.level_code]
            items.append(
                {
                    "id": rep.id,
                    "lat": pub_lat,
                    "lng": pub_lng,
                    "distance_m": int(round(dist)),
                    "level_code": rep.level_code,
                    "level_label": label,
                    "trend": rep.trend,
                    "spot_type": rep.spot_type,
                    "observed_at": rep.observed_at,
                    "status": rep.status,
                    "confirmations": {
                        "still_there": still_there,
                        "receded": receded,
                    },
                    "is_mine": rep.user_id == current_user_id,
                    "has_photo": rep.photo_id is not None,
                }
            )
        return items

    async def get_mine(self, *, user_id: str) -> List[Dict[str, Any]]:
        reports = await self._repo.find_by_user(user_id=user_id)
        items: List[Dict[str, Any]] = []
        for rep in reports:
            orig_lat, orig_lng = parse_wkt_point(rep.location)
            still_there, receded = await self._repo.get_confirmation_counts(rep.id)
            label, _ = LEVEL_MAPPING[rep.level_code]
            items.append(
                {
                    "id": rep.id,
                    "client_report_id": rep.client_report_id,
                    "lat": orig_lat,
                    "lng": orig_lng,
                    "level_code": rep.level_code,
                    "level_label": label,
                    "trend": rep.trend,
                    "spot_type": rep.spot_type,
                    "observed_at": rep.observed_at,
                    "status": rep.status,
                    "trust_score": float(rep.trust_score),
                    "confirmations": {
                        "still_there": still_there,
                        "receded": receded,
                    },
                    "has_photo": rep.photo_id is not None,
                }
            )
        return items

    async def confirm_report(
        self, *, report_id: str, user_id: str, kind: str
    ) -> Dict[str, Any]:
        report = await self._repo.get_by_id(report_id)
        if report is None:
            raise AppException(
                error_code="report_not_found",
                message="Laporan tidak ditemukan.",
                status_code=404,
            )
        if report.user_id == user_id:
            raise AppException(
                error_code="cannot_confirm_own",
                message="Anda tidak dapat mengonfirmasi laporan Anda sendiri.",
                status_code=403,
            )
        existing = await self._repo.get_user_confirmation(report_id, user_id)
        if existing is not None:
            raise AppException(
                error_code="already_confirmed",
                message="Anda sudah mengonfirmasi laporan ini.",
                status_code=409,
            )

        await self._repo.add_confirmation(report_id, user_id, kind)
        from app.api.v1.services.report_trust_service import ReportTrustService

        trust_service = ReportTrustService(
            self._session, repo=self._repo, settings=self._settings
        )
        await trust_service.evaluate_report(report)
        still_there, receded = await self._repo.get_confirmation_counts(report_id)

        await self._session.commit()
        if report.area_id:
            self.invalidate_summary_cache(report.area_id)

        return {
            "report_id": report.id,
            "status": report.status,
            "confirmations": {"still_there": still_there, "receded": receded},
        }

    async def flag_report(
        self, *, report_id: str, user_id: str, reason: str
    ) -> None:
        report = await self._repo.get_by_id(report_id)
        if report is None:
            raise AppException(
                error_code="report_not_found",
                message="Laporan tidak ditemukan.",
                status_code=404,
            )
        existing = await self._repo.get_user_flag(report_id, user_id)
        if existing is not None:
            raise AppException(
                error_code="already_flagged",
                message="Anda sudah melaporkan laporan ini.",
                status_code=409,
            )
        await self._repo.add_flag(report_id, user_id, reason)
        report.flag_count = (report.flag_count or 0) + 1
        if report.flag_count >= self._settings.auto_hide_flag_count:
            report.hidden = True
        await self._session.commit()
        if report.area_id:
            self.invalidate_summary_cache(report.area_id)

    async def delete_report(self, *, report_id: str, user_id: str) -> None:
        report = await self._repo.get_by_id(report_id)
        if report is None:
            raise AppException(
                error_code="report_not_found",
                message="Laporan tidak ditemukan.",
                status_code=404,
            )
        if report.user_id != user_id:
            raise AppException(
                error_code="not_owner",
                message="Anda tidak berhak menghapus laporan milik pengguna lain.",
                status_code=403,
            )
        area_id = report.area_id
        if report.photo_id:
            photo = await self._repo.get_photo_by_id(report.photo_id)
            if photo and photo.storage_path:
                PhotoStorageService.delete_file_safe(photo.storage_path)
        await self._repo.delete_report(report)
        await self._session.commit()
        if area_id:
            self.invalidate_summary_cache(area_id)

    async def upload_photo(
        self,
        *,
        report_id: str,
        user_id: str,
        raw_bytes: bytes,
    ) -> Dict[str, Any]:
        report = await self._repo.get_by_id(report_id)
        if report is None:
            raise AppException(
                error_code="report_not_found",
                message="Laporan tidak ditemukan.",
                status_code=404,
            )
        if report.user_id != user_id:
            raise AppException(
                error_code="not_owner",
                message="Anda tidak berhak mengunggah foto ke laporan pengguna lain.",
                status_code=403,
            )
        if report.photo_id is not None:
            raise AppException(
                error_code="photo_limit",
                message="Laporan ini sudah memiliki foto.",
                status_code=409,
            )

        storage = PhotoStorageService(self._settings)
        photo_id, storage_path, width, height, size_bytes, sha256 = storage.process_and_save(
            raw_bytes
        )
        await self._repo.attach_photo(
            report=report,
            photo_id=photo_id,
            storage_path=storage_path,
            width=width,
            height=height,
            size_bytes=size_bytes,
            sha256=sha256,
        )
        await self._session.commit()
        return {"photo_id": photo_id, "width": width, "height": height}

    async def get_admin_photo_path(self, *, report_id: str) -> str:
        report = await self._repo.get_by_id(report_id)
        if report is None or not report.photo_id:
            raise AppException(
                error_code="report_not_found",
                message="Foto laporan tidak ditemukan.",
                status_code=404,
            )
        photo = await self._repo.get_photo_by_id(report.photo_id)
        if photo is None:
            raise AppException(
                error_code="report_not_found",
                message="Foto laporan tidak ditemukan.",
                status_code=404,
            )
        return photo.storage_path

    async def get_area_summary(
        self, *, area_id: str, window_hours: int = 6
    ) -> Dict[str, Any]:
        now = time.monotonic()
        cached = self._summary_cache.get(area_id)
        if cached is not None:
            expires_at, data = cached
            if now < expires_at:
                return data
        summary = await self._repo.get_area_summary(area_id, window_hours=window_hours)
        self._summary_cache[area_id] = (now + self.SUMMARY_CACHE_TTL_S, summary)
        return summary

    def _serialize_admin_report(self, report) -> Dict[str, Any]:
        lat, lng = parse_wkt_point(report.location)
        label, _ = LEVEL_MAPPING[report.level_code]
        return {
            "id": report.id,
            "user_id": report.user_id,
            "area_id": report.area_id,
            "lat": lat,
            "lng": lng,
            "level_code": report.level_code,
            "level_label": label,
            "trend": report.trend,
            "spot_type": report.spot_type,
            "status": report.status,
            "trust_score": float(report.trust_score),
            "hidden": bool(report.hidden),
            "flag_count": int(report.flag_count or 0),
            "has_photo": report.photo_id is not None,
            "observed_at": report.observed_at,
            "created_at": report.created_at,
        }

    async def list_admin_reports(
        self,
        *,
        flagged_only: bool = False,
        status: Optional[str] = None,
        hidden: Optional[bool] = None,
        limit: int = 50,
    ) -> List[Dict[str, Any]]:
        rows = await self._repo.find_admin_reports(
            flagged_only=flagged_only,
            status=status,
            hidden=hidden,
            limit=limit,
        )
        return [self._serialize_admin_report(rep) for rep in rows]

    async def moderate_report(
        self,
        *,
        report_id: str,
        admin_user_id: str,
        action: str,
        reason: Optional[str] = None,
    ) -> Dict[str, Any]:
        report = await self._repo.get_by_id(report_id)
        if report is None:
            raise AppException(
                error_code="report_not_found",
                message="Laporan tidak ditemukan.",
                status_code=404,
            )

        previous_status = report.status
        from app.api.v1.services.report_trust_service import ReportTrustService

        trust_service = ReportTrustService(
            self._session, repo=self._repo, settings=self._settings
        )

        if action == "hide":
            report.hidden = True
        elif action == "unhide":
            report.hidden = False
        elif action == "reject":
            report.status = "rejected"
            report.hidden = True
            if previous_status != "rejected":
                await trust_service.record_rejection(report.user_id)
        elif action == "verify":
            report.status = "corroborated"
            report.hidden = False
            if previous_status == "pending":
                await trust_service.record_corroboration(report.user_id)

        await self._session.commit()
        if report.area_id:
            self.invalidate_summary_cache(report.area_id)

        logger.info(
            "Admin moderated citizen report",
            extra={
                "admin_user_id": admin_user_id,
                "report_id": report.id,
                "action": action,
                "reason": reason,
                "new_status": report.status,
                "hidden": bool(report.hidden),
            },
        )
        return self._serialize_admin_report(report)
