"""Area Repository SQLAlchemy Implementation."""
from typing import List, Optional
from sqlalchemy import select, exists
from sqlalchemy.ext.asyncio import AsyncSession

from app.domain.entities.area import Area, AreaStatus
from app.domain.interfaces.area_repository import IAreaRepository
from app.domain.value_objects.geography import Coordinate, Latitude, Longitude, AreaCode
from app.domain.value_objects.core import TimestampUTC
from app.persistence.models.area import AreaModel

class SQLAreaRepository(IAreaRepository):
    """SQLAlchemy implementation of the IAreaRepository interface."""

    def __init__(self, session: AsyncSession):
        self._session = session

    def _to_domain(self, model: AreaModel) -> Area:
        """Map ORM model to immutable Domain Entity."""
        # Using model_construct or direct dict instantiation because it's immutable
        return Area(
            id=model.id,
            code=AreaCode(value=model.code),
            name=model.name,
            province=model.province,
            city=model.city,
            district=model.district,
            village=model.village,
            postal_code=model.postal_code,
            center_coordinate=Coordinate(
                latitude=Latitude(value=model.latitude),
                longitude=Longitude(value=model.longitude)
            ),
            boundary_polygon=model.boundary_polygon,
            elevation=model.elevation,
            area_size=model.area_size,
            timezone=model.timezone,
            status=AreaStatus(model.status),
            created_at=TimestampUTC(value=model.created_at),
            updated_at=TimestampUTC(value=model.updated_at)
        )

    def _to_model(self, entity: Area) -> AreaModel:
        """Map Domain Entity to ORM model."""
        return AreaModel(
            id=entity.id,
            code=entity.code.value,
            name=entity.name,
            province=entity.province,
            city=entity.city,
            district=entity.district,
            village=entity.village,
            postal_code=entity.postal_code,
            latitude=entity.center_coordinate.latitude.value,
            longitude=entity.center_coordinate.longitude.value,
            boundary_polygon=entity.boundary_polygon,
            elevation=entity.elevation,
            area_size=entity.area_size,
            timezone=entity.timezone,
            status=entity.status.value,
            created_at=entity.created_at.value,
            updated_at=entity.updated_at.value
        )

    async def save(self, area: Area) -> Area:
        """Save Area entity to the database."""
        model = self._to_model(area)
        merged_model = await self._session.merge(model)
        await self._session.flush()
        return self._to_domain(merged_model)

    async def find_by_id(self, id: str) -> Optional[Area]:
        """Find Area by its ID."""
        result = await self._session.execute(
            select(AreaModel).where(AreaModel.id == id)
        )
        model = result.scalar_one_or_none()
        return self._to_domain(model) if model else None

    async def find_by_code(self, code: str) -> Optional[Area]:
        """Find Area by its Code."""
        result = await self._session.execute(
            select(AreaModel).where(AreaModel.code == code)
        )
        model = result.scalar_one_or_none()
        return self._to_domain(model) if model else None

    async def find_active_areas(self) -> List[Area]:
        """Find all ACTIVE areas."""
        result = await self._session.execute(
            select(AreaModel).where(AreaModel.status == AreaStatus.ACTIVE.value)
        )
        models = result.scalars().all()
        return [self._to_domain(m) for m in models]

    async def exists(self, id: str) -> bool:
        """Check if an Area exists by ID."""
        result = await self._session.execute(
            select(exists().where(AreaModel.id == id))
        )
        return result.scalar() or False

    async def list(self) -> List[Area]:
        """List all areas."""
        result = await self._session.execute(
            select(AreaModel)
        )
        models = result.scalars().all()
        return [self._to_domain(m) for m in models]

    async def delete(self, id: str) -> None:
        """Delete an Area by ID."""
        result = await self._session.execute(
            select(AreaModel).where(AreaModel.id == id)
        )
        model = result.scalar_one_or_none()
        if model:
            await self._session.delete(model)
            await self._session.flush()
