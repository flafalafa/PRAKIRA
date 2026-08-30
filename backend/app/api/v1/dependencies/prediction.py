"""Prediction Dependencies."""
from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession
from app.domain.interfaces.prediction_repository import IPredictionRepository as PredictionRepository
from app.persistence.repositories.prediction_repository import SQLPredictionRepository
from app.api.v1.services.prediction_service import PredictionApplicationService
from app.api.v1.services.prediction_generation_service import PredictionGenerationService
from app.persistence.dependency import get_session_dependency

from app.api.v1.dependencies.area import get_area_mapping_repository, get_area_repository
from app.domain.interfaces.area_mapping_repository import IAreaMappingRepository as AreaMappingRepository
from app.domain.interfaces.area_repository import IAreaRepository as AreaRepository

def get_prediction_repository(session: AsyncSession = Depends(get_session_dependency)) -> PredictionRepository:
    return SQLPredictionRepository(session)

def get_prediction_service(repository: PredictionRepository = Depends(get_prediction_repository)) -> PredictionApplicationService:
    return PredictionApplicationService(repository)

def get_prediction_generation_service(
    session: AsyncSession = Depends(get_session_dependency),
    area_repository: AreaRepository = Depends(get_area_repository),
    mapping_repository: AreaMappingRepository = Depends(get_area_mapping_repository)
) -> PredictionGenerationService:
    return PredictionGenerationService(
        session=session, 
        area_repository=area_repository,
        mapping_repository=mapping_repository
    )
