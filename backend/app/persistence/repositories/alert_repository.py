"""SQL Alert Repository — real PostgreSQL-backed alert persistence."""
from typing import Optional, List, Tuple
from datetime import datetime, timezone

from sqlalchemy import select, func
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.exc import SQLAlchemyError

from app.domain.entities.alert import Alert, AlertLevel, AlertStatus
from app.persistence.models.alert import AlertModel
from app.persistence.mappers.alert_mapper import AlertPersistenceMapper
from app.repositories.exceptions import RepositoryError
from app.core.logger import get_logger

logger = get_logger(__name__)


class SQLAlertRepository:
    """
    PostgreSQL-backed implementation of the Alert repository.

    All methods operate within the provided AsyncSession.
    The caller is responsible for committing or rolling back the transaction.
    """

    def __init__(self, session: AsyncSession) -> None:
        self.session = session

    async def save(self, alert: Alert) -> Alert:
        """Persist a new Alert entity."""
        model = AlertPersistenceMapper.to_model(alert)
        try:
            merged = await self.session.merge(model)
            await self.session.flush()
            return AlertPersistenceMapper.to_domain(merged)
        except SQLAlchemyError as e:
            logger.error(f"Error saving alert: {e}")
            raise RepositoryError(f"Error saving alert: {e}")

    async def get_by_id(self, alert_id: str) -> Optional[Alert]:
        """Retrieve a single alert by its UUID."""
        stmt = select(AlertModel).where(AlertModel.id == alert_id)
        result = await self.session.execute(stmt)
        model = result.scalars().first()
        return AlertPersistenceMapper.to_domain(model) if model else None

    async def get_active_by_area(self, area_id: str) -> Optional[Alert]:
        """Return the most recent ACTIVE alert for an area, or None."""
        stmt = (
            select(AlertModel)
            .where(AlertModel.area_id == area_id, AlertModel.status == AlertStatus.ACTIVE)
            .order_by(AlertModel.issued_at.desc())
            .limit(1)
        )
        result = await self.session.execute(stmt)
        model = result.scalars().first()
        return AlertPersistenceMapper.to_domain(model) if model else None

    async def get_active_equivalent(
        self, area_id: str, alert_level: AlertLevel
    ) -> Optional[Alert]:
        """
        Check if an ACTIVE alert of the same level already exists for the area.
        Used for duplicate prevention.
        """
        stmt = (
            select(AlertModel)
            .where(
                AlertModel.area_id == area_id,
                AlertModel.alert_level == alert_level,
                AlertModel.status == AlertStatus.ACTIVE,
            )
            .limit(1)
        )
        result = await self.session.execute(stmt)
        model = result.scalars().first()
        return AlertPersistenceMapper.to_domain(model) if model else None

    async def list_by_area(
        self,
        area_id: str,
        page: int = 1,
        page_size: int = 20,
        severity: Optional[str] = None,
        status: Optional[str] = None,
    ) -> Tuple[List[Alert], int]:
        """
        Return paginated alert history for an area.
        Returns (alerts, total_count).
        """
        stmt = select(AlertModel).where(AlertModel.area_id == area_id)

        if severity:
            stmt = stmt.where(AlertModel.alert_level == severity)
        if status:
            stmt = stmt.where(AlertModel.status == status)

        # Count total
        count_stmt = select(func.count()).select_from(stmt.subquery())
        total = (await self.session.execute(count_stmt)).scalar() or 0

        # Paginate
        stmt = stmt.order_by(AlertModel.issued_at.desc()).offset((page - 1) * page_size).limit(page_size)
        result = await self.session.execute(stmt)
        alerts = [AlertPersistenceMapper.to_domain(m) for m in result.scalars().all()]
        return alerts, total

    async def list_active_by_area(self, area_id: str) -> List[Alert]:
        """Return all ACTIVE alerts for an area."""
        stmt = (
            select(AlertModel)
            .where(AlertModel.area_id == area_id, AlertModel.status == AlertStatus.ACTIVE)
            .order_by(AlertModel.issued_at.desc())
        )
        result = await self.session.execute(stmt)
        return [AlertPersistenceMapper.to_domain(m) for m in result.scalars().all()]

    async def resolve_active_alerts_for_area(self, area_id: str) -> int:
        """
        Resolve all ACTIVE alerts for an area (e.g., when risk recovers to LOW).
        Returns the number of alerts resolved.
        """
        stmt = (
            select(AlertModel)
            .where(AlertModel.area_id == area_id, AlertModel.status == AlertStatus.ACTIVE)
        )
        result = await self.session.execute(stmt)
        models = result.scalars().all()

        now = datetime.now(timezone.utc)
        count = 0
        for model in models:
            model.status = AlertStatus.RESOLVED
            model.resolved_at = now
            count += 1

        if count:
            await self.session.flush()
            logger.info(f"Resolved {count} active alert(s) for area {area_id}")
        return count

    async def update_alert(self, alert: Alert) -> Alert:
        """Persist changes to an existing alert (e.g., level escalation)."""
        model = AlertPersistenceMapper.to_model(alert)
        try:
            merged = await self.session.merge(model)
            await self.session.flush()
            return AlertPersistenceMapper.to_domain(merged)
        except SQLAlchemyError as e:
            logger.error(f"Error updating alert: {e}")
            raise RepositoryError(f"Error updating alert: {e}")
