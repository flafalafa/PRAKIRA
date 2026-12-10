"""SQLAlchemy Repository for Citizen Flood Reports (R-02)."""
import math
import secrets
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy import and_, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.config.report_settings import LEVEL_MAPPING
from app.persistence.models.flood_report import (
    FloodReportModel,
    ReportConfirmationModel,
    ReportFlagModel,
    ReportPhotoModel,
    ReporterTrustModel,
)


def haversine_distance_m(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    """Compute great-circle distance in meters."""
    r = 6371000.0
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlambda = math.radians(lng2 - lng1)
    a = (
        math.sin(dphi / 2.0) ** 2
        + math.cos(phi1) * math.cos(phi2) * math.sin(dlambda / 2.0) ** 2
    )
    return 2.0 * r * math.asin(min(1.0, math.sqrt(a)))


def shift_public_coordinates(lat: float, lng: float) -> Tuple[float, float]:
    """Randomly offset coordinates by 50-120 meters for public privacy."""
    rng = secrets.SystemRandom()
    distance_m = rng.uniform(50.0, 120.0)
    bearing = rng.uniform(0.0, 2.0 * math.pi)
    d_lat = (distance_m * math.cos(bearing)) / 111320.0
    cos_lat = max(0.1, math.cos(math.radians(lat)))
    d_lng = (distance_m * math.sin(bearing)) / (111320.0 * cos_lat)
    return round(lat + d_lat, 6), round(lng + d_lng, 6)


def point_to_wkt(lat: float, lng: float) -> str:
    return f"POINT({lng} {lat})"


def parse_wkt_point(value: Any) -> Tuple[float, float]:
    """Parse 'POINT(lng lat)' WKT string to (lat, lng)."""
    if isinstance(value, str) and value.upper().startswith("POINT("):
        inner = value[value.find("(") + 1 : value.find(")")].strip()
        parts = inner.split()
        if len(parts) == 2:
            return float(parts[1]), float(parts[0])
    raise ValueError(f"Unsupported point representation: {value!r}")


class SQLReportRepository:
    """Repository managing flood reports, confirmations, flags, photos, and trust."""

    def __init__(self, session: AsyncSession):
        self._session = session

    async def get_by_id(self, report_id: str) -> Optional[FloodReportModel]:
        result = await self._session.execute(
            select(FloodReportModel).where(FloodReportModel.id == report_id)
        )
        return result.scalar_one_or_none()

    async def get_by_client_report_id(
        self, user_id: str, client_report_id: str
    ) -> Optional[FloodReportModel]:
        result = await self._session.execute(
            select(FloodReportModel).where(
                FloodReportModel.user_id == user_id,
                FloodReportModel.client_report_id == client_report_id,
            )
        )
        return result.scalar_one_or_none()

    async def get_or_create_trust(self, user_id: str) -> ReporterTrustModel:
        result = await self._session.execute(
            select(ReporterTrustModel).where(ReporterTrustModel.user_id == user_id)
        )
        trust = result.scalar_one_or_none()
        if trust is None:
            trust = ReporterTrustModel(user_id=user_id, score=0.5)
            self._session.add(trust)
            await self._session.flush()
        return trust

    async def create_report(
        self,
        *,
        user_id: str,
        client_report_id: str,
        lat: float,
        lng: float,
        gps_accuracy_m: Optional[float],
        location_source: str,
        area_id: Optional[str],
        nearest_river_id: Optional[str],
        level_code: int,
        trend: str,
        spot_type: str,
        observed_at: datetime,
        trust_score: float,
        prediction_snapshot: Optional[Dict[str, Any]] = None,
    ) -> FloodReportModel:
        pub_lat, pub_lng = shift_public_coordinates(lat, lng)
        _, level_cm_mid = LEVEL_MAPPING[level_code]

        report = FloodReportModel(
            user_id=user_id,
            client_report_id=client_report_id,
            location=point_to_wkt(lat, lng),
            location_public=point_to_wkt(pub_lat, pub_lng),
            gps_accuracy_m=gps_accuracy_m,
            location_source=location_source,
            area_id=area_id,
            nearest_river_id=nearest_river_id,
            level_code=level_code,
            level_cm_mid=level_cm_mid,
            trend=trend,
            spot_type=spot_type,
            observed_at=observed_at,
            trust_score=max(0.0, min(1.0, trust_score)),
            prediction_snapshot=prediction_snapshot,
        )
        self._session.add(report)

        trust = await self.get_or_create_trust(user_id)
        trust.total_reports = (trust.total_reports or 0) + 1

        await self._session.flush()
        await self._session.refresh(report)
        return report

    async def count_user_reports_since(self, user_id: str, since: datetime) -> int:
        result = await self._session.execute(
            select(func.count(FloodReportModel.id)).where(
                FloodReportModel.user_id == user_id,
                FloodReportModel.created_at >= since,
            )
        )
        return int(result.scalar() or 0)

    async def find_user_reports_since(
        self, user_id: str, since: datetime
    ) -> List[FloodReportModel]:
        result = await self._session.execute(
            select(FloodReportModel).where(
                FloodReportModel.user_id == user_id,
                FloodReportModel.created_at >= since,
            )
        )
        return list(result.scalars().all())

    async def find_nearby(
        self,
        *,
        lat: float,
        lng: float,
        radius_m: int = 2000,
        since_hours: int = 6,
        limit: int = 50,
    ) -> List[Tuple[FloodReportModel, float, float, float]]:
        """Return visible reports within radius_m using location_public only."""
        cutoff = datetime.now(timezone.utc) - timedelta(hours=since_hours)
        stmt = (
            select(FloodReportModel)
            .where(
                FloodReportModel.hidden.is_(False),
                FloodReportModel.observed_at >= cutoff,
                FloodReportModel.status != "rejected",
                or_(
                    FloodReportModel.trust_score >= 0.2,
                    FloodReportModel.status == "corroborated",
                ),
            )
            .order_by(FloodReportModel.observed_at.desc())
        )
        candidates = (await self._session.execute(stmt)).scalars().all()
        matched: List[Tuple[FloodReportModel, float, float, float]] = []
        for rep in candidates:
            pub_lat, pub_lng = parse_wkt_point(rep.location_public)
            dist = haversine_distance_m(lat, lng, pub_lat, pub_lng)
            if dist <= radius_m:
                matched.append((rep, pub_lat, pub_lng, dist))
                if len(matched) >= limit:
                    break
        return matched

    async def find_by_user(
        self, user_id: str, limit: int = 50
    ) -> List[FloodReportModel]:
        stmt = (
            select(FloodReportModel)
            .where(FloodReportModel.user_id == user_id)
            .order_by(FloodReportModel.observed_at.desc())
            .limit(limit)
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def get_confirmation_counts(self, report_id: str) -> Tuple[int, int]:
        rows = (
            await self._session.execute(
                select(ReportConfirmationModel.kind, func.count(ReportConfirmationModel.id))
                .where(ReportConfirmationModel.report_id == report_id)
                .group_by(ReportConfirmationModel.kind)
            )
        ).all()
        still_there = 0
        receded = 0
        for kind, cnt in rows:
            if kind == "still_there":
                still_there = int(cnt)
            elif kind == "receded":
                receded = int(cnt)
        return still_there, receded

    async def get_user_confirmation(
        self, report_id: str, user_id: str
    ) -> Optional[ReportConfirmationModel]:
        result = await self._session.execute(
            select(ReportConfirmationModel).where(
                ReportConfirmationModel.report_id == report_id,
                ReportConfirmationModel.user_id == user_id,
            )
        )
        return result.scalar_one_or_none()

    async def add_confirmation(
        self, report_id: str, user_id: str, kind: str
    ) -> ReportConfirmationModel:
        conf = ReportConfirmationModel(
            report_id=report_id,
            user_id=user_id,
            kind=kind,
        )
        self._session.add(conf)
        await self._session.flush()
        return conf

    async def get_user_flag(
        self, report_id: str, user_id: str
    ) -> Optional[ReportFlagModel]:
        result = await self._session.execute(
            select(ReportFlagModel).where(
                ReportFlagModel.report_id == report_id,
                ReportFlagModel.user_id == user_id,
            )
        )
        return result.scalar_one_or_none()

    async def add_flag(
        self, report_id: str, user_id: str, reason: str
    ) -> ReportFlagModel:
        flag = ReportFlagModel(
            report_id=report_id,
            user_id=user_id,
            reason=reason,
        )
        self._session.add(flag)
        await self._session.flush()
        return flag

    async def get_area_summary(
        self, area_id: str, window_hours: int = 6
    ) -> Dict[str, Any]:
        cutoff = datetime.now(timezone.utc) - timedelta(hours=window_hours)
        rows = (
            await self._session.execute(
                select(FloodReportModel)
                .where(
                    FloodReportModel.area_id == area_id,
                    FloodReportModel.hidden.is_(False),
                    FloodReportModel.status != "rejected",
                    FloodReportModel.observed_at >= cutoff,
                )
                .order_by(FloodReportModel.observed_at.desc())
            )
        ).scalars().all()

        if not rows:
            return {
                "area_id": area_id,
                "window_hours": window_hours,
                "report_count": 0,
                "corroborated_count": 0,
                "max_level_code": None,
                "dominant_trend": None,
                "latest_observed_at": None,
            }

        trend_counts: Dict[str, int] = {}
        corroborated_count = 0
        max_level = 0
        for r in rows:
            if r.status == "corroborated":
                corroborated_count += 1
            if r.level_code > max_level:
                max_level = r.level_code
            trend_counts[r.trend] = trend_counts.get(r.trend, 0) + 1

        dominant_trend = max(trend_counts.items(), key=lambda item: item[1])[0]
        return {
            "area_id": area_id,
            "window_hours": window_hours,
            "report_count": len(rows),
            "corroborated_count": corroborated_count,
            "max_level_code": max_level,
            "dominant_trend": dominant_trend,
            "latest_observed_at": rows[0].observed_at,
        }

    async def get_photo_by_id(self, photo_id: str) -> Optional[ReportPhotoModel]:
        result = await self._session.execute(
            select(ReportPhotoModel).where(ReportPhotoModel.id == photo_id)
        )
        return result.scalar_one_or_none()

    async def attach_photo(
        self,
        *,
        report: FloodReportModel,
        photo_id: str,
        storage_path: str,
        width: int,
        height: int,
        size_bytes: int,
        sha256: str,
    ) -> ReportPhotoModel:
        photo = ReportPhotoModel(
            id=photo_id,
            report_id=report.id,
            storage_path=storage_path,
            width=width,
            height=height,
            size_bytes=size_bytes,
            sha256=sha256,
        )
        self._session.add(photo)
        report.photo_id = photo_id
        await self._session.flush()
        return photo

    async def delete_report(self, report: FloodReportModel) -> None:
        await self._session.delete(report)
        await self._session.flush()

    async def find_active_reports_for_evaluation(self) -> List[FloodReportModel]:
        """Return pending and corroborated visible reports for status evaluation."""
        stmt = select(FloodReportModel).where(
            FloodReportModel.hidden.is_(False),
            FloodReportModel.status.in_(("pending", "corroborated")),
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def find_corroboration_candidates(
        self,
        *,
        observed_at: datetime,
        window_minutes: int,
    ) -> List[FloodReportModel]:
        """Return visible, non-rejected reports within +/- window_minutes of observed_at."""
        obs = (
            observed_at.replace(tzinfo=timezone.utc)
            if observed_at.tzinfo is None
            else observed_at
        )
        start = obs - timedelta(minutes=window_minutes)
        end = obs + timedelta(minutes=window_minutes)
        stmt = select(FloodReportModel).where(
            FloodReportModel.hidden.is_(False),
            FloodReportModel.status != "rejected",
            FloodReportModel.observed_at >= start,
            FloodReportModel.observed_at <= end,
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def get_confirmations_for_report(
        self, report_id: str
    ) -> List[ReportConfirmationModel]:
        stmt = select(ReportConfirmationModel).where(
            ReportConfirmationModel.report_id == report_id
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def find_admin_reports(
        self,
        *,
        flagged_only: bool = False,
        status: Optional[str] = None,
        hidden: Optional[bool] = None,
        limit: int = 50,
    ) -> List[FloodReportModel]:
        """Query reports for admin moderation queue, prioritizing flagged/hidden items."""
        stmt = select(FloodReportModel)
        if flagged_only:
            stmt = stmt.where(
                or_(FloodReportModel.flag_count > 0, FloodReportModel.hidden.is_(True))
            )
        if status is not None:
            stmt = stmt.where(FloodReportModel.status == status)
        if hidden is not None:
            stmt = stmt.where(FloodReportModel.hidden.is_(hidden))
        stmt = stmt.order_by(
            FloodReportModel.flag_count.desc(),
            FloodReportModel.observed_at.desc(),
        ).limit(limit)
        return list((await self._session.execute(stmt)).scalars().all())

    async def get_corroborated_area_summary(
        self, area_id: str, window_hours: int = 2
    ) -> Tuple[int, Optional[int]]:
        """Return (corroborated_count, max_level_code) for corroborated visible reports."""
        cutoff = datetime.now(timezone.utc) - timedelta(hours=window_hours)
        rows = (
            await self._session.execute(
                select(FloodReportModel.level_code).where(
                    FloodReportModel.area_id == area_id,
                    FloodReportModel.hidden.is_(False),
                    FloodReportModel.status == "corroborated",
                    FloodReportModel.observed_at >= cutoff,
                )
            )
        ).scalars().all()
        if not rows:
            return 0, None
        return len(rows), max(int(lvl) for lvl in rows)

    async def find_corroborated_since(
        self, since: datetime
    ) -> List[FloodReportModel]:
        """Return visible corroborated reports observed on or after `since`."""
        stmt = (
            select(FloodReportModel)
            .where(
                FloodReportModel.hidden.is_(False),
                FloodReportModel.status == "corroborated",
                FloodReportModel.observed_at >= since,
            )
            .order_by(FloodReportModel.observed_at.desc())
        )
        return list((await self._session.execute(stmt)).scalars().all())

    async def find_expired_photos(
        self, cutoff: datetime
    ) -> List[ReportPhotoModel]:
        """Return report photos created before `cutoff` for retention cleanup."""
        stmt = select(ReportPhotoModel).where(ReportPhotoModel.created_at < cutoff)
        return list((await self._session.execute(stmt)).scalars().all())

    async def delete_photo_record(self, photo: ReportPhotoModel) -> None:
        """Clear report.photo_id reference and delete the photo metadata row."""
        report = await self.get_by_id(photo.report_id)
        if report is not None and report.photo_id == photo.id:
            report.photo_id = None
        await self._session.delete(photo)
        await self._session.flush()
