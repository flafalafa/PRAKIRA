"""Device Token Repository."""
from typing import List, Optional
from sqlalchemy.future import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.domain.entities.device_token import DeviceToken
from app.persistence.models.device_token import DeviceTokenModel
from app.persistence.mappers.device_token_mapper import DeviceTokenMapper

class SQLDeviceTokenRepository:
    def __init__(self, session: AsyncSession):
        self._session = session

    async def register_or_update(self, token: DeviceToken) -> DeviceToken:
        # Check if token exists
        stmt = select(DeviceTokenModel).where(DeviceTokenModel.token == token.token)
        result = await self._session.execute(stmt)
        model = result.scalar_one_or_none()
        
        if model:
            # Update existing
            model.user_id = token.user_id
            model.platform = token.platform
            model.device_identifier = token.device_identifier
            model.is_active = token.is_active
            model.last_seen_at = token.last_seen_at
            model.updated_at = token.updated_at
        else:
            # Create new
            model = DeviceTokenMapper.to_model(token)
            self._session.add(model)
            
        await self._session.flush()
        return DeviceTokenMapper.to_domain(model)
        
    async def get_active_tokens_for_user(self, user_id: str) -> List[DeviceToken]:
        stmt = select(DeviceTokenModel).where(
            DeviceTokenModel.user_id == user_id,
            DeviceTokenModel.is_active == True
        )
        result = await self._session.execute(stmt)
        return [DeviceTokenMapper.to_domain(m) for m in result.scalars().all()]
        
    async def get_all_active_tokens(self) -> List[DeviceToken]:
        stmt = select(DeviceTokenModel).where(
            DeviceTokenModel.is_active == True
        )
        result = await self._session.execute(stmt)
        return [DeviceTokenMapper.to_domain(m) for m in result.scalars().all()]
        
    async def deactivate_token(self, token_str: str) -> bool:
        stmt = select(DeviceTokenModel).where(DeviceTokenModel.token == token_str)
        result = await self._session.execute(stmt)
        model = result.scalar_one_or_none()
        if model:
            model.is_active = False
            await self._session.flush()
            return True
        return False
