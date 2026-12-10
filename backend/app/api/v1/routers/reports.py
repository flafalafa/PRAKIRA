"""Citizen Flood Report Routers (/reports and /areas/{area_id}/report-summary)."""
from datetime import datetime, timezone
from typing import Optional
from fastapi import APIRouter, Depends, File, Query, Response, UploadFile, status
from fastapi.responses import FileResponse
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.security.context import SecurityContext
from app.api.security.dependencies import get_current_user, require_role
from app.api.security.roles import Role
from app.api.v1.schemas.report import (
    AdminModerateRequest,
    AdminReportItem,
    AdminReportListResponse,
    AreaReportSummaryResponse,
    MyReportsResponse,
    NearbyReportsResponse,
    ReportConfirmRequest,
    ReportConfirmResponse,
    ReportCreateRequest,
    ReportCreateResponse,
    ReportFlagRequest,
    ReportNearbySummary,
    ReportPhotoResponse,
)
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.report_service import ReportService
from app.config.report_settings import LEVEL_MAPPING, get_report_settings
from app.core.exceptions import AppException
from app.persistence.dependency import get_session_dependency

router = APIRouter(prefix="/reports", tags=["Citizen Reports"])
area_reports_router = APIRouter(tags=["Citizen Reports"])
admin_reports_router = APIRouter(prefix="/admin/reports", tags=["Admin Reports"])


async def _ensure_reports_enabled(
    session: AsyncSession,
    user_id: str,
    area_id: str | None = None,
) -> None:
    enabled = await FeatureFlagService(session).is_enabled(
        "citizen_reports_enabled",
        area_id=area_id,
        user_id=user_id,
    )
    if not enabled:
        raise AppException(
            error_code="FEATURE_DISABLED",
            message="Fitur laporan warga belum diaktifkan.",
            status_code=404,
        )


@router.post("", response_model=ReportCreateResponse, status_code=status.HTTP_201_CREATED)
async def create_report(
    body: ReportCreateRequest,
    response: Response,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> ReportCreateResponse:
    await _ensure_reports_enabled(session, context.principal_id)
    service = ReportService(session)
    created_new, report, nearby_count, nearby_max = await service.create_report(
        user_id=context.principal_id,
        client_report_id=body.client_report_id,
        lat=body.lat,
        lng=body.lng,
        gps_accuracy_m=body.gps_accuracy_m,
        location_source=body.location_source.value,
        level_code=body.level_code,
        trend=body.trend.value,
        spot_type=body.spot_type.value,
        observed_at=body.observed_at,
    )
    if not created_new:
        response.status_code = status.HTTP_200_OK

    label, _ = LEVEL_MAPPING[report.level_code]
    return ReportCreateResponse(
        id=report.id,
        client_report_id=report.client_report_id,
        status=report.status,
        trust_score=float(report.trust_score),
        level_code=report.level_code,
        level_label=label,
        nearby_summary=ReportNearbySummary(
            radius_m=1000,
            reports_last_2h=nearby_count,
            max_level_code=nearby_max,
        ),
    )


@router.get("/nearby", response_model=NearbyReportsResponse)
async def get_nearby_reports(
    lat: float = Query(..., ge=-90.0, le=90.0),
    lng: float = Query(..., ge=-180.0, le=180.0),
    radius_m: int = Query(default=2000, ge=100, le=5000),
    since_hours: int = Query(default=6, ge=1, le=12),
    limit: int = Query(default=50, ge=1, le=100),
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> NearbyReportsResponse:
    await _ensure_reports_enabled(session, context.principal_id)
    items = await ReportService(session).get_nearby(
        lat=lat,
        lng=lng,
        radius_m=radius_m,
        since_hours=since_hours,
        limit=limit,
        current_user_id=context.principal_id,
    )
    return NearbyReportsResponse(
        items=items,
        generated_at=datetime.now(timezone.utc),
    )


@router.get("/mine", response_model=MyReportsResponse)
async def get_my_reports(
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> MyReportsResponse:
    await _ensure_reports_enabled(session, context.principal_id)
    items = await ReportService(session).get_mine(user_id=context.principal_id)
    return MyReportsResponse(
        items=items,
        generated_at=datetime.now(timezone.utc),
    )


@router.post("/{report_id}/confirm", response_model=ReportConfirmResponse)
async def confirm_report(
    report_id: str,
    body: ReportConfirmRequest,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> ReportConfirmResponse:
    await _ensure_reports_enabled(session, context.principal_id)
    result = await ReportService(session).confirm_report(
        report_id=report_id,
        user_id=context.principal_id,
        kind=body.kind.value,
    )
    return ReportConfirmResponse(**result)


@router.post("/{report_id}/flag", status_code=status.HTTP_204_NO_CONTENT)
async def flag_report(
    report_id: str,
    body: ReportFlagRequest,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> Response:
    await _ensure_reports_enabled(session, context.principal_id)
    await ReportService(session).flag_report(
        report_id=report_id,
        user_id=context.principal_id,
        reason=body.reason.value,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("/{report_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_report(
    report_id: str,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> Response:
    await _ensure_reports_enabled(session, context.principal_id)
    await ReportService(session).delete_report(
        report_id=report_id,
        user_id=context.principal_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/{report_id}/photo",
    response_model=ReportPhotoResponse,
    status_code=status.HTTP_201_CREATED,
)
async def upload_report_photo(
    report_id: str,
    file: UploadFile = File(...),
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> ReportPhotoResponse:
    await _ensure_reports_enabled(session, context.principal_id)
    photos_enabled = await FeatureFlagService(session).is_enabled(
        "citizen_report_photos", user_id=context.principal_id
    )
    if not photos_enabled:
        raise AppException(
            error_code="FEATURE_DISABLED",
            message="Fitur unggah foto laporan belum diaktifkan.",
            status_code=404,
        )

    max_bytes = get_report_settings().photo_max_bytes
    raw_bytes = await file.read(max_bytes + 1)
    result = await ReportService(session).upload_photo(
        report_id=report_id,
        user_id=context.principal_id,
        raw_bytes=raw_bytes,
    )
    return ReportPhotoResponse(**result)


@area_reports_router.get(
    "/{area_id}/report-summary",
    response_model=AreaReportSummaryResponse,
)
async def get_area_report_summary(
    area_id: str,
    context: SecurityContext = Depends(get_current_user),
    session: AsyncSession = Depends(get_session_dependency),
) -> AreaReportSummaryResponse:
    await _ensure_reports_enabled(session, context.principal_id, area_id=area_id)
    summary = await ReportService(session).get_area_summary(area_id=area_id)
    return AreaReportSummaryResponse(**summary)


@admin_reports_router.get("", response_model=AdminReportListResponse)
async def admin_list_reports(
    flagged_only: bool = Query(default=False),
    status_filter: Optional[str] = Query(default=None, alias="status"),
    hidden: Optional[bool] = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> AdminReportListResponse:
    items = await ReportService(session).list_admin_reports(
        flagged_only=flagged_only,
        status=status_filter,
        hidden=hidden,
        limit=limit,
    )
    return AdminReportListResponse(
        items=items,
        generated_at=datetime.now(timezone.utc),
    )


@admin_reports_router.patch("/{report_id}/moderate", response_model=AdminReportItem)
async def admin_moderate_report(
    report_id: str,
    body: AdminModerateRequest,
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> AdminReportItem:
    item = await ReportService(session).moderate_report(
        report_id=report_id,
        admin_user_id=context.principal_id,
        action=body.action.value,
        reason=body.reason,
    )
    return AdminReportItem(**item)


@admin_reports_router.get("/{report_id}/photo")
async def admin_get_report_photo(
    report_id: str,
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
):
    path = await ReportService(session).get_admin_photo_path(report_id=report_id)
    return FileResponse(path, media_type="image/webp")
