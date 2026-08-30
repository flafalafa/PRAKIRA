"""Area Mapping Repository SQLAlchemy Implementation."""
from typing import List, Optional
from sqlalchemy import select, and_
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.exc import IntegrityError

from app.domain.entities.area_mapping import AreaProviderMapping
from app.domain.interfaces.area_mapping_repository import IAreaMappingRepository
from app.domain.value_objects.core import TimestampUTC
from app.domain.exceptions.area_exceptions import AreaProviderMappingAlreadyExists
from app.persistence.models.area_mapping import AreaProviderMappingModel

class SQLAreaMappingRepository(IAreaMappingRepository):
    """SQLAlchemy implementation of the IAreaMappingRepository interface."""

    def __init__(self, session: AsyncSession):
        self._session = session

    def _to_domain(self, model: AreaProviderMappingModel) -> AreaProviderMapping:
        """Map ORM model to immutable Domain Entity."""
        return AreaProviderMapping(
            id=model.id,
            area_id=model.area_id,
            provider=model.provider,
            external_code=model.external_code,
            created_at=TimestampUTC(value=model.created_at),
            updated_at=TimestampUTC(value=model.updated_at)
        )

    def _to_model(self, entity: AreaProviderMapping) -> AreaProviderMappingModel:
        """Map Domain Entity to ORM model."""
        return AreaProviderMappingModel(
            id=entity.id,
            area_id=entity.area_id,
            provider=entity.provider,
            external_code=entity.external_code,
            created_at=entity.created_at.value,
            updated_at=entity.updated_at.value
        )

    async def save(self, mapping: AreaProviderMapping) -> AreaProviderMapping:
        """Save mapping entity to the database."""
        model = self._to_model(mapping)
        try:
            merged_model = await self._session.merge(model)
            await self._session.flush()
            return self._to_domain(merged_model)
        except IntegrityError as e:
            await self._session.rollback()
            raise AreaProviderMappingAlreadyExists(
                f"Mapping for provider '{mapping.provider}' already exists for area '{mapping.area_id}'."
            ) from e

    async def find_by_id(self, id: str) -> Optional[AreaProviderMapping]:
        """Find mapping by its ID."""
        result = await self._session.execute(
            select(AreaProviderMappingModel).where(AreaProviderMappingModel.id == id)
        )
        model = result.scalar_one_or_none()
        return self._to_domain(model) if model else None

    async def find_by_area_and_provider(self, area_id: str, provider: str) -> Optional[AreaProviderMapping]:
        """Find a specific mapping for an area by provider name."""
        result = await self._session.execute(
            select(AreaProviderMappingModel).where(
                and_(
                    AreaProviderMappingModel.area_id == area_id,
                    AreaProviderMappingModel.provider == provider
                )
            )
        )
        model = result.scalar_one_or_none()
        return self._to_domain(model) if model else None

    async def list_by_area(self, area_id: str) -> List[AreaProviderMapping]:
        """List all mappings for a specific area."""
        result = await self._session.execute(
            select(AreaProviderMappingModel).where(AreaProviderMappingModel.area_id == area_id)
        )
        models = result.scalars().all()
        return [self._to_domain(m) for m in models]

    async def delete(self, id: str) -> None:
        """Delete a mapping by ID."""
        result = await self._session.execute(
            select(AreaProviderMappingModel).where(AreaProviderMappingModel.id == id)
        )
        model = result.scalar_one_or_none()
        if model:
            await self._session.delete(model)
            await self._session.flush()
