"""Notification & Alert Dependencies — real PostgreSQL-backed wiring."""
from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.dependency import get_session_dependency
from app.persistence.repositories.alert_repository import SQLAlertRepository
from app.api.v1.services.alert_service import AlertApplicationService
from app.api.v1.services.notification_service import NotificationApplicationService


def get_alert_repository(
    session: AsyncSession = Depends(get_session_dependency),
) -> SQLAlertRepository:
    """Runtime Dependency Injection for Alert Repository (PostgreSQL-backed)."""
    return SQLAlertRepository(session)


def get_alert_service(
    repository: SQLAlertRepository = Depends(get_alert_repository),
) -> AlertApplicationService:
    """Runtime Dependency Injection for Alert Application Service."""
    return AlertApplicationService(repository=repository)


# --- Notification service remains a mock stub until FCM sprint ---
# FCM push delivery is explicitly OUT OF SCOPE for Sprint 9E.41.
class _MockNotificationRepository:
    async def get_by_id(self, id: str):
        return None

    async def list_by_area_and_user(self, area_id: str, user_id: str):
        return []


def get_notification_service() -> NotificationApplicationService:
    """
    Notification push delivery service.
    FCM integration is deferred to Sprint 9E.42.
    Returns a stub to preserve the existing API contract.
    """
    return NotificationApplicationService(_MockNotificationRepository())
