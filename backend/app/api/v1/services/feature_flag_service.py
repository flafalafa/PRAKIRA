"""Feature Flag Evaluation & Management Service."""
import time
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppException
from app.core.logger import get_logger
from app.persistence.models.feature_flag import FeatureFlagModel
from app.persistence.repositories.feature_flag_repository import SQLFeatureFlagRepository

logger = get_logger(__name__)

KNOWN_FEATURE_FLAGS: Tuple[str, ...] = (
    "citizen_reports_enabled",
    "citizen_report_photos",
    "citizen_report_push",
    "citizen_report_live_effect",
    "outdoor_enabled",
    "outdoor_reminders",
)


class FeatureFlagService:
    """Evaluates and updates feature flags with a 60s in-memory cache."""

    CACHE_TTL_SECONDS: float = 60.0
    _cache: Dict[str, Tuple[float, List[Dict[str, Any]]]] = {}

    def __init__(self, session: AsyncSession):
        self._session = session
        self._repo = SQLFeatureFlagRepository(session)

    @classmethod
    def invalidate_cache(cls) -> None:
        """Clear all cached flag snapshots (used on admin updates / kill switch)."""
        cls._cache.clear()

    async def _load_scope_rows(self, area_id: Optional[str]) -> List[Dict[str, Any]]:
        cache_key = area_id or "__global__"
        now = time.monotonic()
        cached = self._cache.get(cache_key)
        if cached is not None:
            expires_at, rows = cached
            if now < expires_at:
                return rows

        models = await self._repo.list_for_scope(area_id)
        rows = [
            {
                "key": m.key,
                "scope_area_id": m.scope_area_id,
                "enabled": bool(m.enabled),
                "config": dict(m.config or {}),
            }
            for m in models
        ]
        self._cache[cache_key] = (now + self.CACHE_TTL_SECONDS, rows)
        return rows

    @staticmethod
    def _resolve_from_rows(
        rows: List[Dict[str, Any]],
        key: str,
        area_id: Optional[str],
        user_id: Optional[str],
    ) -> bool:
        if key not in KNOWN_FEATURE_FLAGS:
            return False

        area_match: Optional[Dict[str, Any]] = None
        global_match: Optional[Dict[str, Any]] = None

        for row in rows:
            if row["key"] != key:
                continue
            if area_id is not None and row["scope_area_id"] == area_id:
                area_match = row
            elif row["scope_area_id"] is None:
                global_match = row

        chosen = area_match if area_match is not None else global_match
        if chosen is None or not chosen["enabled"]:
            return False

        allowlist = chosen["config"].get("allowlist_user_ids")
        if isinstance(allowlist, list) and len(allowlist) > 0:
            if not user_id:
                return False
            return str(user_id) in {str(uid) for uid in allowlist}

        return True

    async def is_enabled(
        self,
        key: str,
        area_id: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> bool:
        """Evaluate a single feature flag for an optional area and user."""
        if key not in KNOWN_FEATURE_FLAGS:
            return False
        rows = await self._load_scope_rows(area_id)
        return self._resolve_from_rows(rows, key, area_id, user_id)

    async def get_all_flags(
        self,
        area_id: Optional[str] = None,
        user_id: Optional[str] = None,
    ) -> Dict[str, bool]:
        """Evaluate all known feature flags for an optional area and user."""
        rows = await self._load_scope_rows(area_id)
        return {
            key: self._resolve_from_rows(rows, key, area_id, user_id)
            for key in KNOWN_FEATURE_FLAGS
        }

    async def update_flag(
        self,
        *,
        key: str,
        enabled: bool,
        scope_area_id: Optional[str],
        config: Optional[Dict[str, Any]],
        changed_by: str,
    ) -> FeatureFlagModel:
        """Update a known feature flag, record audit trail, and clear cache."""
        if key not in KNOWN_FEATURE_FLAGS:
            raise AppException(
                error_code="FLAG_NOT_FOUND",
                message=f"Unknown feature flag: {key}",
                status_code=404,
            )

        old_enabled, updated = await self._repo.upsert_flag(
            key=key,
            scope_area_id=scope_area_id,
            enabled=enabled,
            config=config,
            updated_by=changed_by,
        )
        await self._session.commit()
        self.invalidate_cache()
        logger.info(
            "Feature flag updated",
            extra={
                "flag_key": key,
                "scope_area_id": scope_area_id,
                "old_enabled": old_enabled,
                "new_enabled": enabled,
                "changed_by": changed_by,
            },
        )
        return updated
