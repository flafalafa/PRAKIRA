"""Alert Application Service — uses real SQLAlertRepository."""
from typing import List, Tuple

from app.persistence.repositories.alert_repository import SQLAlertRepository
from app.api.v1.schemas.alert import AlertFilterParams
from app.api.v1.schemas.pagination import PaginationMeta
from app.domain.entities.alert import Alert
from app.exceptions.not_found import NotFoundException
from app.core.logger import get_logger

logger = get_logger(__name__)


class AlertApplicationService:
    """
    Application service for alert queries consumed by the API layer.

    Uses SQLAlertRepository for all persistence operations.
    No MockRepository — this is production-ready.
    """

    def __init__(self, repository: SQLAlertRepository) -> None:
        self.repository = repository

    async def get_active_alert(self, area_id: str) -> Alert:
        """Return the current active alert for an area."""
        alert = await self.repository.get_active_by_area(area_id)
        if not alert:
            raise NotFoundException(f"No active alert found for area {area_id}")
        return alert

    async def get_alert(self, alert_id: str) -> Alert:
        """Return a specific alert by its ID."""
        alert = await self.repository.get_by_id(alert_id)
        if not alert:
            raise NotFoundException(f"Alert {alert_id} not found")
        return alert

    async def list_alerts(
        self, area_id: str, filters: AlertFilterParams
    ) -> Tuple[List[Alert], PaginationMeta]:
        """Return paginated alert history for an area with optional filters."""
        alerts, total = await self.repository.list_by_area(
            area_id=area_id,
            page=filters.page,
            page_size=filters.page_size,
            severity=filters.severity,
            status=filters.status,
        )

        total_pages = max(1, (total + filters.page_size - 1) // filters.page_size)
        pagination = PaginationMeta(
            page=filters.page,
            page_size=filters.page_size,
            total=total,
            total_pages=total_pages,
            has_next=filters.page < total_pages,
            has_previous=filters.page > 1,
        )

        return alerts, pagination
