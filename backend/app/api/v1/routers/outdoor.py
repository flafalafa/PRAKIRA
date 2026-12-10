"""Outdoor Activities, Rain Window, Warnings & Reminders Routers (/outdoor/*) (O-07)."""
from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user, require_role
from app.api.security.roles import Role
from app.api.v1.schemas.outdoor import (
    ActivityProfileListResponse,
    OutdoorReminderCreateRequest,
    OutdoorReminderItemResponse,
    OutdoorReminderListResponse,
    OutdoorWarningsResponse,
    RainEvalSummaryResponse,
    RainWindowResponse,
)
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.outdoor_service import OutdoorService
from app.api.v1.services.rain_eval_service import RainEvalService
from app.core.exceptions import AppException
from app.persistence.dependency import get_session_dependency

router = APIRouter(prefix="/outdoor", tags=["Kegiatan Outdoor"])
admin_outdoor_router = APIRouter(
    prefix="/admin/outdoor", tags=["Admin Kegiatan Outdoor"]
)


async def _ensure_outdoor_enabled(session: AsyncSession, user_id: str) -> None:
    if not await FeatureFlagService(session).is_enabled(
        "outdoor_enabled", user_id=user_id
    ):
        raise AppException(
            error_code="FEATURE_DISABLED",
            message="Fitur Kegiatan Outdoor belum diaktifkan.",
            status_code=404,
        )


async def _ensure_reminders_enabled(session: AsyncSession, user_id: str) -> None:
    flag_srv = FeatureFlagService(session)
    if not (
        await flag_srv.is_enabled("outdoor_enabled", user_id=user_id)
        and await flag_srv.is_enabled("outdoor_reminders", user_id=user_id)
    ):
        raise AppException(
            error_code="FEATURE_DISABLED",
            message="Fitur Pengingat Aktivitas Outdoor belum diaktifkan.",
            status_code=404,
        )


@router.get("/activities", response_model=ActivityProfileListResponse)
async def get_outdoor_activities(
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> ActivityProfileListResponse:
    await _ensure_outdoor_enabled(session, context.principal_id)
    return ActivityProfileListResponse(
        items=OutdoorService.list_activities(),
        generated_at=datetime.now(timezone.utc),
    )


@router.get("/rain-window", response_model=RainWindowResponse)
async def get_rain_window(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lng: float = Query(..., ge=-180.0, le=180.0),
    activity: str = Query(default="run", max_length=32),
    duration_min: Optional[int] = Query(default=None, ge=15, le=240),
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> RainWindowResponse:
    await _ensure_outdoor_enabled(session, context.principal_id)
    data = await OutdoorService(session).get_rain_window(
        lat=lat,
        lng=lng,
        activity=activity,
        duration_min=duration_min,
        user_id=context.principal_id,
    )
    return RainWindowResponse(**data)


@router.get("/warnings", response_model=OutdoorWarningsResponse)
async def get_outdoor_warnings(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lng: float = Query(..., ge=-180.0, le=180.0),
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> OutdoorWarningsResponse:
    await _ensure_outdoor_enabled(session, context.principal_id)
    items = await OutdoorService(session).get_active_warnings(lat=lat, lng=lng)
    return OutdoorWarningsResponse(
        active=bool(items),
        items=items,
        generated_at=datetime.now(timezone.utc),
    )


@router.post(
    "/reminders",
    response_model=OutdoorReminderItemResponse,
    status_code=status.HTTP_201_CREATED,
)
async def create_outdoor_reminder(
    body: OutdoorReminderCreateRequest,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> OutdoorReminderItemResponse:
    await _ensure_reminders_enabled(session, context.principal_id)
    item = await OutdoorService(session).create_reminder(
        user_id=context.principal_id,
        lat=body.lat,
        lng=body.lng,
        activity_type=body.activity_type.value,
        target_time=body.target_time,
        notify_before_minutes=body.notify_before_minutes,
    )
    return OutdoorReminderItemResponse(**item)


@router.get("/reminders", response_model=OutdoorReminderListResponse)
async def list_outdoor_reminders(
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> OutdoorReminderListResponse:
    await _ensure_reminders_enabled(session, context.principal_id)
    items = await OutdoorService(session).list_reminders(user_id=context.principal_id)
    return OutdoorReminderListResponse(
        items=items,
        generated_at=datetime.now(timezone.utc),
    )


@router.delete(
    "/reminders/{reminder_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def cancel_outdoor_reminder(
    reminder_id: str,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> Response:
    await _ensure_reminders_enabled(session, context.principal_id)
    await OutdoorService(session).cancel_reminder(
        reminder_id=reminder_id,
        user_id=context.principal_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@admin_outdoor_router.get("/eval-summary", response_model=RainEvalSummaryResponse)
async def get_outdoor_eval_summary(
    days: int = Query(default=14, ge=1, le=180),
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> RainEvalSummaryResponse:
    summary = await RainEvalService(session).get_eval_summary(days=days)
    return RainEvalSummaryResponse(**summary)
