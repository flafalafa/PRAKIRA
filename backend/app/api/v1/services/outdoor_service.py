"""Application service for Outdoor Activities, Rain Window (Section II.6), Warnings & Reminders (O-07).

Privacy & constraints:
- Never stores user coordinates for Rain Window or Warnings queries.
- 60-second response cache keyed ONLY by 0.01 deg cell + activity + duration.
- Never logs coordinates with > 2 decimal places (`round(lat, 2)`).
- Rain forecast window is capped strictly at <= 60 minutes (0..60 timeline).
- Never makes lightning forecast claims; official BMKG CAP warnings are shown verbatim.
- Returns HTTP 200 with `verdict="unavailable"` when radar frames are missing or > 40m old.
"""
from __future__ import annotations

import logging
import time
from collections import deque
from datetime import datetime, timedelta, timezone
from typing import Any, Deque, Dict, List, Optional, Tuple

import httpx
from sqlalchemy.ext.asyncio import AsyncSession

from app.collectors.providers.outdoor.bmkg_nowcast_client import BMKGNowcastClient
from app.collectors.providers.outdoor.frame_store import RadarFrameStore
from app.collectors.providers.outdoor.radar_provider import (
    RadarProvider,
    RainViewerRadarProvider,
)
from app.core.exceptions import AppException
from app.domain.outdoor.activities import ACTIVITY_PROFILES
from app.domain.outdoor.geo_tiles import is_in_jabodetabek
from app.domain.outdoor.rain_window import evaluate_rain_window_from_mosaic
from app.persistence.repositories.outdoor_reminder_repository import (
    SQLOutdoorReminderRepository,
)

logger = logging.getLogger(__name__)


class OutdoorService:
    """Service coordinating Outdoor Activities, Rain Window, BMKG Warnings, and Reminders."""

    CELL_CACHE_TTL_S = 60.0
    RATE_LIMIT_PER_MIN = 20

    _cell_cache: Dict[str, Tuple[float, Dict[str, Any]]] = {}
    _user_hits: Dict[str, Deque[float]] = {}

    def __init__(
        self,
        session: AsyncSession,
        *,
        radar_provider: Optional[RadarProvider] = None,
        bmkg_client: Optional[BMKGNowcastClient] = None,
        reminder_repo: Optional[SQLOutdoorReminderRepository] = None,
        http_client: Optional[httpx.AsyncClient] = None,
    ) -> None:
        self._session = session
        self._radar_provider = radar_provider or RainViewerRadarProvider(
            http_client=http_client
        )
        self._bmkg_client = bmkg_client or BMKGNowcastClient(http_client=http_client)
        self._reminder_repo = reminder_repo or SQLOutdoorReminderRepository(session)
        self._http_client = http_client

    @classmethod
    def invalidate_cache(cls) -> None:
        cls._cell_cache.clear()
        cls._user_hits.clear()

    @classmethod
    def check_user_rate_limit(cls, user_id: str) -> None:
        now_m = time.monotonic()
        window_start = now_m - 60.0
        q = cls._user_hits.setdefault(user_id, deque())
        while q and q[0] < window_start:
            q.popleft()
        if len(q) >= cls.RATE_LIMIT_PER_MIN:
            raise AppException(
                error_code="rate_limited",
                message="Melebihi batas 20 permintaan Jendela Hujan per menit.",
                status_code=429,
            )
        q.append(now_m)

    @staticmethod
    def list_activities() -> List[Dict[str, Any]]:
        return [
            {
                "key": p.key,
                "label": p.label,
                "durations_min": list(p.durations_min),
                "default_duration_min": p.default_duration_min,
                "threshold_class": p.threshold_class,
                "buffer_min": p.buffer_min,
                "static_advice": p.static_advice,
            }
            for p in ACTIVITY_PROFILES.values()
        ]

    @staticmethod
    def _ensure_in_jabodetabek(lat: float, lng: float) -> None:
        if not is_in_jabodetabek(lat, lng):
            raise AppException(
                error_code="out_of_coverage",
                message="Lokasi berada di luar jangkauan Jabodetabek.",
                status_code=422,
            )

    async def get_active_warnings(
        self,
        *,
        lat: float,
        lng: float,
        now: Optional[datetime] = None,
    ) -> List[Dict[str, Any]]:
        self._ensure_in_jabodetabek(lat, lng)
        current = now or datetime.now(timezone.utc)
        if current.tzinfo is None:
            current = current.replace(tzinfo=timezone.utc)

        matched: List[Dict[str, Any]] = []
        try:
            alerts = await self._bmkg_client.fetch_active_alerts(jabodetabek_only=True)
            for alert in alerts:
                if self._bmkg_client.alert_matches_location(
                    alert, lat, lng, now=current
                ):
                    matched.append(
                        {
                            "identifier": alert.identifier,
                            "event": alert.event,
                            "urgency": alert.urgency,
                            "severity": alert.severity,
                            "certainty": alert.certainty,
                            "headline": alert.headline,
                            "description": alert.description,
                            "area_desc": alert.area_desc,
                            "effective": alert.effective,
                            "expires": alert.expires,
                            "source": "BMKG",
                        }
                    )
        except Exception as exc:
            logger.warning(
                "BMKG warning lookup failed",
                extra={"lat_2dp": round(lat, 2), "lng_2dp": round(lng, 2), "error": str(exc)},
            )
        return matched

    async def get_rain_window(
        self,
        *,
        lat: float,
        lng: float,
        activity: str = "run",
        duration_min: Optional[int] = None,
        user_id: Optional[str] = None,
        now: Optional[datetime] = None,
    ) -> Dict[str, Any]:
        self._ensure_in_jabodetabek(lat, lng)
        if activity not in ACTIVITY_PROFILES:
            raise AppException(
                error_code="invalid_activity",
                message=f"Jenis aktivitas '{activity}' tidak dikenal.",
                status_code=422,
            )
        profile = ACTIVITY_PROFILES[activity]
        dur = duration_min if duration_min is not None else profile.default_duration_min
        if dur < 15 or dur > 240:
            raise AppException(
                error_code="invalid_duration",
                message="Durasi aktivitas harus di antara 15 sampai 240 menit.",
                status_code=422,
            )

        if user_id:
            self.check_user_rate_limit(user_id)

        lat_cell = round(lat, 2)
        lng_cell = round(lng, 2)
        cache_key = f"{lat_cell:.2f}:{lng_cell:.2f}:{activity}:{dur}"
        now_m = time.monotonic()
        cached = self._cell_cache.get(cache_key)
        if cached is not None and now_m < cached[0]:
            return cached[1]

        current = now or datetime.now(timezone.utc)
        if current.tzinfo is None:
            current = current.replace(tzinfo=timezone.utc)

        # Ensure frame store is populated if empty
        if RadarFrameStore.get_latest_frame() is None:
            await RadarFrameStore.ingest_latest(
                provider=self._radar_provider,
                http_client=self._http_client,
            )

        latest_frame = RadarFrameStore.get_latest_frame()
        motion = RadarFrameStore.get_motion()
        data_time: Optional[datetime] = None
        data_age_min: Optional[int] = None
        latest_classes = None
        origin_px = (0, 0)

        if latest_frame is not None:
            data_time = latest_frame.time_utc
            data_age_min = max(
                0, int((current - latest_frame.time_utc).total_seconds() // 60)
            )
            latest_classes = latest_frame.classes
            origin_px = latest_frame.origin_px

        warnings = await self.get_active_warnings(lat=lat, lng=lng, now=current)
        top_warn = warnings[0] if warnings else None
        official_warning = {
            "active": top_warn is not None,
            "headline": top_warn["headline"] if top_warn else None,
            "event": top_warn["event"] if top_warn else None,
            "expires_at": top_warn["expires"] if top_warn else None,
            "source": "BMKG",
        }

        eval_res = evaluate_rain_window_from_mosaic(
            lat=lat,
            lng=lng,
            profile=profile,
            duration_min=dur,
            latest_classes=latest_classes,
            origin_px=origin_px,
            data_age_min=data_age_min,
            motion=motion,
            official_warning_active=official_warning["active"],
        )

        latest_template: Optional[str] = None
        try:
            meta = await self._radar_provider.get_radar_metadata()
            if meta.frames:
                latest_template = meta.frames[-1].tile_url_template
        except Exception:
            latest_template = None

        result: Dict[str, Any] = {
            "generated_at": current,
            "data_time": data_time,
            "data_age_min": data_age_min,
            "status": eval_res["status"],
            "verdict": eval_res["verdict"],
            "activity": profile.key,
            "duration_min": dur,
            "static_advice": profile.static_advice,
            "rain_now": eval_res["rain_now"],
            "first_rain": eval_res["first_rain"],
            "clear_after_min": eval_res["clear_after_min"],
            "timeline": eval_res["timeline"],
            "confidence": eval_res["confidence"],
            "official_warning": official_warning,
            "notes": eval_res["notes"],
            "source": {
                "radar": "rainviewer",
                "attribution": "Weather data by RainViewer",
                "attribution_url": "https://www.rainviewer.com",
                "max_zoom": 7,
                "latest_tile_url_template": latest_template,
            },
        }

        self._cell_cache[cache_key] = (now_m + self.CELL_CACHE_TTL_S, result)
        logger.info(
            "Served outdoor rain window",
            extra={
                "user_id": user_id,
                "lat_2dp": lat_cell,
                "lng_2dp": lng_cell,
                "activity": profile.key,
                "duration_min": dur,
                "verdict": result["verdict"],
                "status": result["status"],
                "official_warning_active": official_warning["active"],
            },
        )
        return result

    async def create_reminder(
        self,
        *,
        user_id: str,
        lat: float,
        lng: float,
        activity_type: str,
        target_time: datetime,
        notify_before_minutes: int,
    ) -> Dict[str, Any]:
        self._ensure_in_jabodetabek(lat, lng)
        now = datetime.now(timezone.utc)
        target_utc = (
            target_time.replace(tzinfo=timezone.utc)
            if target_time.tzinfo is None
            else target_time.astimezone(timezone.utc)
        )
        if target_utc <= now:
            raise AppException(
                error_code="invalid_target_time",
                message="Waktu target pengingat harus di masa depan.",
                status_code=422,
            )
        if target_utc - now > timedelta(hours=24):
            raise AppException(
                error_code="target_time_too_far",
                message="Pengingat aktivitas hanya dapat dijadwalkan hingga 24 jam ke depan.",
                status_code=422,
            )

        day_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
        today_count = await self._reminder_repo.count_user_reminders_since(
            user_id, day_start
        )
        if today_count >= 3:
            raise AppException(
                error_code="reminder_daily_limit",
                message="Maksimal 3 pengingat per pengguna per hari.",
                status_code=429,
            )

        rem = await self._reminder_repo.create_reminder(
            user_id=user_id,
            lat=lat,
            lng=lng,
            activity_type=activity_type,
            target_time=target_utc,
            notify_before_minutes=notify_before_minutes,
        )
        await self._session.commit()
        logger.info(
            "Outdoor reminder created",
            extra={
                "user_id": user_id,
                "reminder_id": rem.id,
                "lat_2dp": rem.lat_rounded,
                "lng_2dp": rem.lng_rounded,
            },
        )
        return self._serialize_reminder(rem)

    async def list_reminders(self, *, user_id: str) -> List[Dict[str, Any]]:
        rows = await self._reminder_repo.find_by_user(user_id)
        return [self._serialize_reminder(r) for r in rows]

    async def cancel_reminder(self, *, reminder_id: str, user_id: str) -> None:
        rem = await self._reminder_repo.get_by_id(reminder_id)
        if rem is None:
            raise AppException(
                error_code="reminder_not_found",
                message="Pengingat tidak ditemukan.",
                status_code=404,
            )
        if rem.user_id != user_id:
            raise AppException(
                error_code="not_owner",
                message="Anda tidak berhak membatalkan pengingat milik pengguna lain.",
                status_code=403,
            )
        await self._reminder_repo.cancel_reminder(rem)
        await self._session.commit()

    async def dispatch_due_reminders(
        self,
        *,
        now: Optional[datetime] = None,
        fcm_client: Optional[Any] = None,
    ) -> Dict[str, int]:
        """Evaluate due outdoor reminders and send non-emergency FCM notifications."""
        from app.notification.providers.fcm.client import FCMClient
        from app.persistence.repositories.device_token_repository import (
            SQLDeviceTokenRepository,
        )

        current = now or datetime.now(timezone.utc)
        if current.tzinfo is None:
            current = current.replace(tzinfo=timezone.utc)

        due = await self._reminder_repo.find_due_reminders(now=current)
        client = fcm_client or FCMClient()
        token_repo = SQLDeviceTokenRepository(self._session)
        sent_count = 0
        expired_count = 0
        skipped_go = 0

        for rem in due:
            target_utc = (
                rem.target_time.replace(tzinfo=timezone.utc)
                if rem.target_time.tzinfo is None
                else rem.target_time.astimezone(timezone.utc)
            )
            if current > target_utc + timedelta(minutes=30):
                await self._reminder_repo.mark_expired(rem)
                expired_count += 1
                continue

            act_key = rem.activity_type if rem.activity_type in ACTIVITY_PROFILES else "run"
            rw = await self.get_rain_window(
                lat=float(rem.lat_rounded),
                lng=float(rem.lng_rounded),
                activity=act_key,
                now=current,
            )
            verdict = str(rw["verdict"])

            # Per Section II.9: send push ONLY when verdict is tight, wait, or raining_now
            if verdict in ("tight", "wait", "raining_now"):
                tokens = await token_repo.get_active_tokens_for_user(rem.user_id)
                first_rain = rw.get("first_rain")
                eta_txt = (
                    f"Hujan diperkirakan ~{first_rain['eta_min']} menit lagi."
                    if first_rain
                    else "Hujan terdeteksi di sekitar area aktivitas Anda."
                )
                title = "Pengingat Jendela Hujan PRAKIRA"
                body = f"{eta_txt} Aktivitas {ACTIVITY_PROFILES[act_key].label} Anda berstatus {verdict}."

                for dev in tokens:
                    try:
                        await client.send(
                            {
                                "token": dev.token,
                                "notification": {"title": title, "body": body},
                                "data": {
                                    "type": "outdoor_reminder",
                                    "channel_id": "outdoor_rain",
                                    "alert_level": "INFO",
                                    "reminder_id": rem.id,
                                    "verdict": verdict,
                                },
                            }
                        )
                    except Exception as exc:
                        logger.warning(
                            "Failed sending outdoor reminder FCM",
                            extra={"reminder_id": rem.id, "error": str(exc)},
                        )
                sent_count += 1
            else:
                skipped_go += 1

            await self._reminder_repo.mark_sent(
                rem,
                rain_risk=verdict.upper(),
                sent_at=current,
            )

        purged_count = await self._reminder_repo.delete_older_than_target(
            current - timedelta(hours=2)
        )
        await self._session.commit()
        return {
            "checked": len(due),
            "sent": sent_count,
            "expired": expired_count,
            "skipped_go": skipped_go,
            "purged": purged_count,
        }

    @staticmethod
    def _serialize_reminder(rem) -> Dict[str, Any]:
        return {
            "id": rem.id,
            "lat_rounded": float(rem.lat_rounded),
            "lng_rounded": float(rem.lng_rounded),
            "activity_type": rem.activity_type,
            "target_time": rem.target_time,
            "notify_before_minutes": int(rem.notify_before_minutes),
            "notify_at": rem.notify_at,
            "status": rem.status,
            "last_rain_risk": rem.last_rain_risk,
            "sent_at": rem.sent_at,
            "created_at": rem.created_at,
        }
