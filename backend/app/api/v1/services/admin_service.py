"""Service layer for Admin Users & Login/Device Activity views."""
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from sqlalchemy import func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppException
from app.persistence.models.device_token import DeviceTokenModel
from app.persistence.models.user import UserModel
from app.persistence.models.user_login_event import UserLoginEventModel


class AdminService:
    """Provides sanitized user directory, account controls, and device/login logs."""

    def __init__(self, session: AsyncSession):
        self._session = session

    async def list_users(
        self,
        *,
        q: Optional[str] = None,
        auth_provider: Optional[str] = None,
        limit: int = 50,
        offset: int = 0,
    ) -> Dict[str, Any]:
        # Summary counts across all users
        total_users = int(
            (await self._session.execute(select(func.count(UserModel.id)))).scalar_one() or 0
        )
        google_users = int(
            (
                await self._session.execute(
                    select(func.count(UserModel.id)).where(UserModel.auth_provider == "google")
                )
            ).scalar_one()
            or 0
        )
        local_users = int(
            (
                await self._session.execute(
                    select(func.count(UserModel.id)).where(UserModel.auth_provider == "local")
                )
            ).scalar_one()
            or 0
        )
        active_users = int(
            (
                await self._session.execute(
                    select(func.count(UserModel.id)).where(UserModel.is_active.is_(True))
                )
            ).scalar_one()
            or 0
        )
        verified_users = int(
            (
                await self._session.execute(
                    select(func.count(UserModel.id)).where(UserModel.is_verified.is_(True))
                )
            ).scalar_one()
            or 0
        )

        filters = []
        if q and q.strip():
            term = f"%{q.strip().lower()}%"
            filters.append(
                or_(
                    func.lower(func.coalesce(UserModel.email, "")).like(term),
                    func.lower(func.coalesce(UserModel.full_name, "")).like(term),
                    func.lower(UserModel.username).like(term),
                )
            )
        if auth_provider and auth_provider.strip():
            filters.append(UserModel.auth_provider == auth_provider.strip().lower())

        count_stmt = select(func.count(UserModel.id))
        list_stmt = select(UserModel)
        for cond in filters:
            count_stmt = count_stmt.where(cond)
            list_stmt = list_stmt.where(cond)

        filtered_total = int((await self._session.execute(count_stmt)).scalar_one() or 0)
        list_stmt = (
            list_stmt.order_by(
                func.coalesce(UserModel.last_login_at, UserModel.created_at).desc(),
                UserModel.created_at.desc(),
            )
            .limit(limit)
            .offset(offset)
        )
        users = (await self._session.execute(list_stmt)).scalars().all()

        user_ids = [u.id for u in users]
        device_counts: Dict[str, int] = {}
        if user_ids:
            dc_rows = (
                await self._session.execute(
                    select(DeviceTokenModel.user_id, func.count(DeviceTokenModel.id))
                    .where(
                        DeviceTokenModel.user_id.in_(user_ids),
                        DeviceTokenModel.is_active.is_(True),
                    )
                    .group_by(DeviceTokenModel.user_id)
                )
            ).all()
            device_counts = {str(uid): int(cnt) for uid, cnt in dc_rows}

        items: List[Dict[str, Any]] = [
            {
                "id": str(u.id),
                "email": u.email,
                "username": u.username,
                "full_name": u.full_name,
                "auth_provider": u.auth_provider,
                "role": u.role.value if hasattr(u.role, "value") else str(u.role),
                "is_active": bool(u.is_active),
                "is_verified": bool(u.is_verified),
                "created_at": u.created_at,
                "last_login_at": u.last_login_at,
                "last_login_method": u.last_login_method,
                "last_login_platform": u.last_login_platform,
                "last_login_device": u.last_login_device,
                "active_devices_count": device_counts.get(str(u.id), 0),
            }
            for u in users
        ]

        return {
            "summary": {
                "total_users": total_users,
                "google_users": google_users,
                "local_users": local_users,
                "active_users": active_users,
                "verified_users": verified_users,
            },
            "items": items,
            "total": filtered_total,
            "limit": limit,
            "offset": offset,
            "generated_at": datetime.now(timezone.utc),
        }

    async def update_user_status(
        self,
        *,
        target_user_id: str,
        is_active: bool,
        admin_user_id: str,
    ) -> Dict[str, Any]:
        if target_user_id == admin_user_id and not is_active:
            raise AppException(
                error_code="cannot_deactivate_self",
                message="Akun admin yang sedang login tidak dapat menonaktifkan dirinya sendiri.",
                status_code=400,
            )

        res = await self._session.execute(
            select(UserModel).where(UserModel.id == target_user_id)
        )
        user = res.scalar_one_or_none()
        if user is None:
            raise AppException(
                error_code="user_not_found",
                message="Pengguna tidak ditemukan.",
                status_code=404,
            )

        user.is_active = bool(is_active)
        await self._session.commit()
        await self._session.refresh(user)
        return {
            "id": str(user.id),
            "email": user.email,
            "username": user.username,
            "full_name": user.full_name,
            "auth_provider": user.auth_provider,
            "role": user.role.value if hasattr(user.role, "value") else str(user.role),
            "is_active": bool(user.is_active),
            "is_verified": bool(user.is_verified),
            "created_at": user.created_at,
            "last_login_at": user.last_login_at,
            "last_login_method": user.last_login_method,
            "last_login_platform": user.last_login_platform,
            "last_login_device": user.last_login_device,
            "active_devices_count": 0,
        }

    async def list_login_activity(
        self,
        *,
        q: Optional[str] = None,
        platform: Optional[str] = None,
        auth_method: Optional[str] = None,
        limit: int = 50,
        offset: int = 0,
    ) -> Dict[str, Any]:
        filters = []
        if q and q.strip():
            term = f"%{q.strip().lower()}%"
            filters.append(
                or_(
                    func.lower(func.coalesce(UserModel.email, "")).like(term),
                    func.lower(func.coalesce(UserModel.full_name, "")).like(term),
                    func.lower(func.coalesce(UserLoginEventModel.device_name, "")).like(term),
                    func.lower(func.coalesce(UserLoginEventModel.ip_address, "")).like(term),
                )
            )
        if platform and platform.strip():
            filters.append(func.lower(func.coalesce(UserLoginEventModel.platform, "")) == platform.strip().lower())
        if auth_method and auth_method.strip():
            filters.append(func.lower(UserLoginEventModel.auth_method) == auth_method.strip().lower())

        count_stmt = (
            select(func.count(UserLoginEventModel.id))
            .select_from(UserLoginEventModel)
            .join(UserModel, UserModel.id == UserLoginEventModel.user_id)
        )
        events_stmt = (
            select(UserLoginEventModel, UserModel.email, UserModel.full_name)
            .join(UserModel, UserModel.id == UserLoginEventModel.user_id)
        )
        for cond in filters:
            count_stmt = count_stmt.where(cond)
            events_stmt = events_stmt.where(cond)

        total_events = int((await self._session.execute(count_stmt)).scalar_one() or 0)
        events_stmt = (
            events_stmt.order_by(UserLoginEventModel.logged_in_at.desc())
            .limit(limit)
            .offset(offset)
        )
        event_rows = (await self._session.execute(events_stmt)).all()

        events = [
            {
                "id": str(ev.id),
                "user_id": str(ev.user_id),
                "email": email,
                "full_name": full_name,
                "auth_method": ev.auth_method,
                "platform": ev.platform,
                "device_name": ev.device_name,
                "os_version": ev.os_version,
                "app_version": ev.app_version,
                "user_agent": ev.user_agent,
                "ip_address": ev.ip_address,
                "logged_in_at": ev.logged_in_at,
            }
            for ev, email, full_name in event_rows
        ]

        dev_stmt = (
            select(DeviceTokenModel, UserModel.email, UserModel.full_name)
            .join(UserModel, UserModel.id == DeviceTokenModel.user_id)
        )
        if q and q.strip():
            term = f"%{q.strip().lower()}%"
            dev_stmt = dev_stmt.where(
                or_(
                    func.lower(func.coalesce(UserModel.email, "")).like(term),
                    func.lower(func.coalesce(UserModel.full_name, "")).like(term),
                    func.lower(func.coalesce(DeviceTokenModel.device_identifier, "")).like(term),
                )
            )
        dev_stmt = dev_stmt.order_by(DeviceTokenModel.last_seen_at.desc()).limit(100)
        dev_rows = (await self._session.execute(dev_stmt)).all()

        devices = [
            {
                "id": str(dt.id),
                "user_id": str(dt.user_id),
                "email": email,
                "full_name": full_name,
                "platform": dt.platform.value if hasattr(dt.platform, "value") else str(dt.platform),
                "device_identifier": dt.device_identifier,
                "is_active": bool(dt.is_active),
                "last_seen_at": dt.last_seen_at,
                "created_at": dt.created_at,
            }
            for dt, email, full_name in dev_rows
        ]
        total_active_devices = int(
            (
                await self._session.execute(
                    select(func.count(DeviceTokenModel.id)).where(DeviceTokenModel.is_active.is_(True))
                )
            ).scalar_one()
            or 0
        )

        return {
            "events": events,
            "devices": devices,
            "total_events": total_events,
            "total_active_devices": total_active_devices,
            "generated_at": datetime.now(timezone.utc),
        }
