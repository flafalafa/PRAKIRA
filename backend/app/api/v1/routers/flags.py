"""Feature Flag Routers (/config/flags and /admin/flags/{key})."""
from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user, require_role
from app.api.security.roles import Role
from app.api.v1.schemas.feature_flag import (
    FlagsResponse,
    FlagUpdateRequest,
    FlagUpdateResponse,
)
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.persistence.dependency import get_session_dependency

router = APIRouter(tags=["Feature Flags"])


@router.get("/config/flags", response_model=FlagsResponse)
async def get_feature_flags(
    area_id: Optional[str] = Query(default=None, max_length=64),
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> FlagsResponse:
    """Return evaluated feature flags for the current user and optional area."""
    service = FeatureFlagService(session)
    flags = await service.get_all_flags(area_id=area_id, user_id=context.principal_id)
    return FlagsResponse(
        flags=flags,
        generated_at=datetime.now(timezone.utc),
    )


@router.put("/admin/flags/{key}", response_model=FlagUpdateResponse)
async def update_feature_flag(
    key: str,
    body: FlagUpdateRequest,
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> FlagUpdateResponse:
    """Enable/disable a feature flag globally or per-area (admin only)."""
    service = FeatureFlagService(session)
    updated = await service.update_flag(
        key=key,
        enabled=body.enabled,
        scope_area_id=body.scope_area_id,
        config=body.config,
        changed_by=context.principal_id,
    )
    return FlagUpdateResponse(
        key=updated.key,
        scope_area_id=updated.scope_area_id,
        enabled=bool(updated.enabled),
        config=dict(updated.config or {}),
        updated_at=updated.updated_at or datetime.now(timezone.utc),
    )
