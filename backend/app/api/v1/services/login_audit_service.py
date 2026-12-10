"""Service for recording user sign-in events and device metadata."""
from datetime import datetime, timezone
from typing import Optional
from fastapi import Request
from sqlalchemy import update
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.logger import get_logger
from app.persistence.models.user import UserModel
from app.persistence.models.user_login_event import UserLoginEventModel

logger = get_logger(__name__)


def _infer_platform(user_agent: str) -> str:
    ua = user_agent.lower()
    if "android" in ua:
        return "android"
    if "iphone" in ua or "ipad" in ua or "ios" in ua or "darwin" in ua:
        return "ios"
    if "mozilla" in ua or "chrome" in ua or "safari" in ua or "firefox" in ua:
        return "web"
    if "dart" in ua:
        return "mobile"
    return "unknown"


def _infer_device_name(user_agent: str, platform: str) -> str:
    if not user_agent:
        return f"Perangkat ({platform})"
    trimmed = user_agent.strip()
    if len(trimmed) > 120:
        trimmed = trimmed[:117] + "..."
    return trimmed


def _extract_client_ip(request: Request) -> Optional[str]:
    cf_ip = request.headers.get("cf-connecting-ip")
    if cf_ip:
        return cf_ip.strip()[:64]
    xff = request.headers.get("x-forwarded-for")
    if xff:
        return xff.split(",")[0].strip()[:64]
    if request.client and request.client.host:
        return request.client.host[:64]
    return None


class LoginAuditService:
    """Persists user login history and updates UserModel.last_login_* summary."""

    def __init__(self, session: AsyncSession):
        self._session = session

    async def record_from_request(
        self,
        *,
        http_request: Request,
        user_id: str,
        auth_method: str,
        device_name: Optional[str] = None,
        device_platform: Optional[str] = None,
        os_version: Optional[str] = None,
        app_version: Optional[str] = None,
    ) -> None:
        user_agent = (http_request.headers.get("user-agent") or "")[:512]
        raw_platform = (
            device_platform
            or http_request.headers.get("x-device-platform")
            or _infer_platform(user_agent)
        )
        platform = raw_platform.strip().lower()[:32] or "unknown"

        raw_device = (
            device_name
            or http_request.headers.get("x-device-name")
            or _infer_device_name(user_agent, platform)
        )
        clean_device = raw_device.strip()[:255]

        raw_os = os_version or http_request.headers.get("x-os-version")
        clean_os = raw_os.strip()[:128] if raw_os else None

        raw_app_ver = app_version or http_request.headers.get("x-app-version")
        clean_app_ver = raw_app_ver.strip()[:64] if raw_app_ver else None

        ip_address = _extract_client_ip(http_request)
        now = datetime.now(timezone.utc)

        event = UserLoginEventModel(
            user_id=user_id,
            auth_method=auth_method[:32],
            platform=platform,
            device_name=clean_device,
            os_version=clean_os,
            app_version=clean_app_ver,
            user_agent=user_agent or None,
            ip_address=ip_address,
            logged_in_at=now,
        )
        self._session.add(event)
        await self._session.execute(
            update(UserModel)
            .where(UserModel.id == user_id)
            .values(
                last_login_at=now,
                last_login_method=auth_method[:32],
                last_login_platform=platform,
                last_login_device=clean_device,
            )
        )
        await self._session.commit()
