"""Device API Schemas."""
from pydantic import BaseModel, Field
from typing import Optional
from app.domain.entities.device_token import DevicePlatform

class DeviceRegistrationRequest(BaseModel):
    token: str = Field(..., min_length=1)
    platform: DevicePlatform
    device_identifier: Optional[str] = None

class DeviceRegistrationResponse(BaseModel):
    id: str
    token: str
    platform: DevicePlatform
    is_active: bool

class DeviceUnregistrationRequest(BaseModel):
    token: str = Field(..., min_length=1)
