"""Devices Router."""
from fastapi import APIRouter, Depends
from typing import Dict, Any
from app.api.v1.schemas.response import SuccessResponse
from app.api.v1.schemas.device import DeviceRegistrationRequest, DeviceRegistrationResponse, DeviceUnregistrationRequest
from app.api.v1.dependencies import get_request_metadata
from app.api.v1.dependencies.device import get_device_token_repository
from app.api.security.dependencies import get_current_user
from app.api.security.context import SecurityContext
from app.persistence.repositories.device_token_repository import SQLDeviceTokenRepository
from app.domain.entities.device_token import DeviceToken
from app.core.logger import get_logger

logger = get_logger(__name__)
router = APIRouter(tags=["Devices"])

@router.post("/devices/register", response_model=SuccessResponse[DeviceRegistrationResponse])
async def register_device(
    request: DeviceRegistrationRequest,
    repository: SQLDeviceTokenRepository = Depends(get_device_token_repository),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(get_current_user)
):
    logger.info(f"Device registration requested by {user.principal_id} for platform {request.platform}")
    
    token = DeviceToken.create(
        user_id=user.principal_id,
        token=request.token,
        platform=request.platform,
        device_identifier=request.device_identifier
    )
    
    saved_token = await repository.register_or_update(token)
    
    response_data = DeviceRegistrationResponse(
        id=saved_token.id,
        token=saved_token.token,
        platform=saved_token.platform,
        is_active=saved_token.is_active
    )
    
    return SuccessResponse(data=response_data, request_id=meta["request_id"])

@router.post("/devices/unregister", response_model=SuccessResponse[dict])
async def unregister_device(
    request: DeviceUnregistrationRequest,
    repository: SQLDeviceTokenRepository = Depends(get_device_token_repository),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(get_current_user)
):
    logger.info(f"Device unregistration requested by {user.principal_id}")
    await repository.deactivate_token(request.token)
    return SuccessResponse(data={"success": True}, request_id=meta["request_id"])
