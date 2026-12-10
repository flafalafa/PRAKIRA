"""SQLAlchemy Repository for Feature Flags and Audit Logs."""
from typing import Any, Dict, List, Optional, Tuple
from sqlalchemy import or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.models.feature_flag import (
    FeatureFlagAuditModel,
    FeatureFlagModel,
)


class SQLFeatureFlagRepository:
    """Repository managing feature flag persistence and audit trail."""

    def __init__(self, session: AsyncSession):
        self._session = session

    async def list_for_scope(self, area_id: Optional[str]) -> List[FeatureFlagModel]:
        """Return global flags plus optional area-specific overrides."""
        if area_id:
            stmt = select(FeatureFlagModel).where(
                or_(
                    FeatureFlagModel.scope_area_id.is_(None),
                    FeatureFlagModel.scope_area_id == area_id,
                )
            )
        else:
            stmt = select(FeatureFlagModel).where(
                FeatureFlagModel.scope_area_id.is_(None)
            )
        result = await self._session.execute(stmt)
        return list(result.scalars().all())

    async def get_by_key_and_scope(
        self, key: str, scope_area_id: Optional[str]
    ) -> Optional[FeatureFlagModel]:
        """Find a single flag row by key and exact scope."""
        if scope_area_id is None:
            stmt = select(FeatureFlagModel).where(
                FeatureFlagModel.key == key,
                FeatureFlagModel.scope_area_id.is_(None),
            )
        else:
            stmt = select(FeatureFlagModel).where(
                FeatureFlagModel.key == key,
                FeatureFlagModel.scope_area_id == scope_area_id,
            )
        result = await self._session.execute(stmt)
        return result.scalar_one_or_none()

    async def upsert_flag(
        self,
        *,
        key: str,
        scope_area_id: Optional[str],
        enabled: bool,
        config: Optional[Dict[str, Any]],
        updated_by: Optional[str],
    ) -> Tuple[Optional[bool], FeatureFlagModel]:
        """Insert or update a feature flag and append an audit entry."""
        existing = await self.get_by_key_and_scope(key, scope_area_id)
        old_enabled: Optional[bool] = existing.enabled if existing else None

        if existing is None:
            flag_row = FeatureFlagModel(
                key=key,
                scope_area_id=scope_area_id,
                enabled=enabled,
                config=config if config is not None else {},
                updated_by=updated_by,
            )
            self._session.add(flag_row)
        else:
            existing.enabled = enabled
            if config is not None:
                existing.config = config
            existing.updated_by = updated_by
            flag_row = existing

        audit_row = FeatureFlagAuditModel(
            key=key,
            scope_area_id=scope_area_id,
            old_enabled=old_enabled,
            new_enabled=enabled,
            changed_by=updated_by,
        )
        self._session.add(audit_row)
        await self._session.flush()
        await self._session.refresh(flag_row)
        return old_enabled, flag_row
