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

class AreaCoverageRequestSchema(BaseModel):
    user_id: Optional[str] = None
    latitude: float
    longitude: float
    address: str
    rt_rw: Optional[str] = None
    subdistrict: Optional[str] = None
    district: Optional[str] = None
    city: Optional[str] = None
    notes: Optional[str] = None

class MicroFloodZoneSchema(BaseModel):
    zone_id: str
    area_id: str
    rw: str
    rt: Optional[str] = None
    vulnerability_tier: str  # TINGGI, SEDANG, RENDAH
    historical_avg_depth_cm: float
    historical_max_depth_cm: float
    sink_risk_score: float  # Topographic sink depression score (0.0 to 1.0)
    data_source: str  # e.g., 'JakartaOpenData_BPBD', 'DEMNAS_BIG_8m', 'PetaBencana_API'
    description: Optional[str] = None
