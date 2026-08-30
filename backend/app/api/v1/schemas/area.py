"""Area API Schemas."""
from pydantic import BaseModel
from typing import Optional
from datetime import datetime
from app.api.v1.schemas.location import LocationResponse

class AreaResponse(BaseModel):
    area_id: str
    area_name: str
    area_code: str
    status: str
    area_type: str
    location: Optional[LocationResponse] = None
    created_at: datetime
    updated_at: datetime

class CoordinateSchema(BaseModel):
    latitude: float
    longitude: float

class AreaCreateRequest(BaseModel):
    code: str
    name: str
    province: str
    city: str
    district: str
    village: str
    postal_code: str
    center_coordinate: CoordinateSchema
    boundary_polygon: Optional[str] = None
    elevation: float
    area_size: float
    timezone: str = "Asia/Jakarta"

class AreaUpdateRequest(BaseModel):
    name: Optional[str] = None
    center_coordinate: Optional[CoordinateSchema] = None
    boundary_polygon: Optional[str] = None
    elevation: Optional[float] = None
    area_size: Optional[float] = None

class AreaProviderMappingCreateRequest(BaseModel):
    provider: str
    external_code: str

class AreaProviderMappingResponse(BaseModel):
    id: str
    area_id: str
    provider: str
    external_code: str
    created_at: datetime
    updated_at: datetime
