"""Area Dependencies."""
from fastapi import Depends
from typing import List, Optional
from sqlalchemy.ext.asyncio import AsyncSession

from app.persistence.dependency import get_session_dependency
from app.domain.interfaces.area_repository import IAreaRepository as AreaRepository
from app.domain.interfaces.area_mapping_repository import IAreaMappingRepository as AreaMappingRepository
from app.persistence.repositories.area_repository import SQLAreaRepository
from app.persistence.repositories.area_mapping_repository import SQLAreaMappingRepository
from app.api.v1.services.area_service import AreaApplicationService

def get_area_repository(session: AsyncSession = Depends(get_session_dependency)) -> AreaRepository:
    """Runtime Dependency Injection for Area Repository."""
    return SQLAreaRepository(session)

def get_area_mapping_repository(session: AsyncSession = Depends(get_session_dependency)) -> AreaMappingRepository:
    """Runtime Dependency Injection for Area Mapping Repository."""
    return SQLAreaMappingRepository(session)

def get_area_service(
    repository: AreaRepository = Depends(get_area_repository),
    mapping_repository: AreaMappingRepository = Depends(get_area_mapping_repository)
) -> AreaApplicationService:
    return AreaApplicationService(repository=repository, mapping_repository=mapping_repository)
