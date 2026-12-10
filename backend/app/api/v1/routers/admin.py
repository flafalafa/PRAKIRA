"""Admin Dashboard APIs (/admin/users, /admin/login-activity)."""
from typing import Optional
from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.security.context import SecurityContext
from app.api.security.dependencies import require_role
from app.api.security.roles import Role
from app.api.v1.schemas.admin import (
    AdminLoginActivityResponse,
    AdminUserItemSchema,
    AdminUsersListResponse,
    AdminUserStatusUpdateRequest,
)
from app.api.v1.services.admin_service import AdminService
from app.persistence.dependency import get_session_dependency

api_admin_router = APIRouter(prefix="/admin", tags=["Admin Dashboard"])


@api_admin_router.get("/users", response_model=AdminUsersListResponse)
async def list_admin_users(
    q: Optional[str] = Query(default=None, max_length=120),
    auth_provider: Optional[str] = Query(default=None, max_length=32),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> AdminUsersListResponse:
    data = await AdminService(session).list_users(
        q=q,
        auth_provider=auth_provider,
        limit=limit,
        offset=offset,
    )
    return AdminUsersListResponse(**data)


@api_admin_router.patch(
    "/users/{user_id}/status",
    response_model=AdminUserItemSchema,
)
async def update_admin_user_status(
    user_id: str,
    body: AdminUserStatusUpdateRequest,
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> AdminUserItemSchema:
    item = await AdminService(session).update_user_status(
        target_user_id=user_id,
        is_active=body.is_active,
        admin_user_id=context.principal_id,
    )
    return AdminUserItemSchema(**item)


@api_admin_router.get("/login-activity", response_model=AdminLoginActivityResponse)
async def list_admin_login_activity(
    q: Optional[str] = Query(default=None, max_length=120),
    platform: Optional[str] = Query(default=None, max_length=32),
    auth_method: Optional[str] = Query(default=None, max_length=32),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    context: SecurityContext = Depends(require_role(Role.ADMIN)),
    session: AsyncSession = Depends(get_session_dependency),
) -> AdminLoginActivityResponse:
    data = await AdminService(session).list_login_activity(
        q=q,
        platform=platform,
        auth_method=auth_method,
        limit=limit,
        offset=offset,
    )
    return AdminLoginActivityResponse(**data)
