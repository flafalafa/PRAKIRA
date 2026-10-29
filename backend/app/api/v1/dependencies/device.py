"""Device Dependencies."""
from fastapi import Depends
from sqlalchemy.ext.asyncio import AsyncSession
from app.persistence.dependency import get_session_dependency
from app.persistence.repositories.device_token_repository import SQLDeviceTokenRepository

def get_device_token_repository(session: AsyncSession = Depends(get_session_dependency)) -> SQLDeviceTokenRepository:
    return SQLDeviceTokenRepository(session)
