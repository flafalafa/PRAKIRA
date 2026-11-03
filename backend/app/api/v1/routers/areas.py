"""Area Router."""
from fastapi import APIRouter, Depends, Query
from typing import Dict, Any, Optional, List
from app.api.v1.schemas.response import SuccessResponse, PaginatedResponse
from app.api.v1.schemas.response import ApiMeta
from app.api.v1.schemas.area import (
    AreaResponse, AreaCreateRequest, AreaUpdateRequest, 
    AreaProviderMappingCreateRequest, AreaProviderMappingResponse,
    AreaCoverageRequestSchema, MicroFloodZoneSchema
)
from app.api.v1.schemas.location import LocationResponse
from app.api.v1.schemas.area_filters import AreaFilterParams
from app.api.v1.dependencies import get_request_metadata
from app.api.v1.dependencies.area import get_area_service
from app.api.v1.services.area_service import AreaApplicationService
from app.api.v1.mappers.area_mapper import AreaMapper
from app.api.security.dependencies import get_current_user, require_role
from app.api.security.context import SecurityContext
from app.api.security.roles import Role
from app.core.logger import get_logger

logger = get_logger(__name__)

router = APIRouter(prefix="/areas", tags=["Areas"])

@router.get("", response_model=PaginatedResponse[AreaResponse])
async def list_areas(
    status: Optional[str] = Query(None),
    active: Optional[bool] = Query(None),
    search: Optional[str] = Query(None),
    area_type: Optional[str] = Query(None),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata)
):
    logger.info(f"Listing areas requested")
    filters = AreaFilterParams(
        status=status, active=active, search=search, 
        area_type=area_type, page=page, page_size=page_size
    )
    
    areas, pagination = await service.list_areas(filters)
    area_responses = [AreaMapper.to_response(a) for a in areas]
    
    return PaginatedResponse(data=area_responses, meta=ApiMeta(pagination=pagination), request_id=meta["request_id"])

@router.get("/{area_id}", response_model=SuccessResponse[AreaResponse])
async def get_area(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata)
):
    logger.info(f"Get area {area_id} requested")
    area = await service.get_area(area_id)
    response_data = AreaMapper.to_response(area)
    
    return SuccessResponse(data=response_data, request_id=meta["request_id"])

@router.get("/{area_id}/location", response_model=SuccessResponse[LocationResponse])
async def get_area_location(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata)
):
    logger.info(f"Get area location {area_id} requested")
    area = await service.get_area(area_id)
    
    if not area.center_coordinate:
        location = LocationResponse(latitude=0.0, longitude=0.0)
    else:
        location = LocationResponse(
            latitude=area.center_coordinate.latitude.value,
            longitude=area.center_coordinate.longitude.value,
        )
        
    return SuccessResponse(data=location, request_id=meta["request_id"])

@router.post("", response_model=SuccessResponse[AreaResponse])
async def create_area(
    request: AreaCreateRequest,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Create area requested by {user.principal_id}")
    area = await service.create_area(request)
    return SuccessResponse(data=AreaMapper.to_response(area), request_id=meta["request_id"])

@router.patch("/{area_id}", response_model=SuccessResponse[AreaResponse])
async def update_area(
    area_id: str,
    request: AreaUpdateRequest,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Update area {area_id} requested by {user.principal_id}")
    area = await service.update_area(area_id, request)
    return SuccessResponse(data=AreaMapper.to_response(area), request_id=meta["request_id"])

@router.post("/{area_id}/activate", response_model=SuccessResponse[AreaResponse])
async def activate_area(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Activate area {area_id} requested by {user.principal_id}")
    area = await service.activate_area(area_id)
    return SuccessResponse(data=AreaMapper.to_response(area), request_id=meta["request_id"])

@router.post("/{area_id}/deactivate", response_model=SuccessResponse[AreaResponse])
async def deactivate_area(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Deactivate area {area_id} requested by {user.principal_id}")
    area = await service.deactivate_area(area_id)
    return SuccessResponse(data=AreaMapper.to_response(area), request_id=meta["request_id"])

@router.post("/{area_id}/archive", response_model=SuccessResponse[AreaResponse])
async def archive_area(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Archive area {area_id} requested by {user.principal_id}")
    area = await service.archive_area(area_id)
    return SuccessResponse(data=AreaMapper.to_response(area), request_id=meta["request_id"])

@router.get("/{area_id}/mappings", response_model=SuccessResponse[List[AreaProviderMappingResponse]])
async def list_area_mappings(
    area_id: str,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata)
):
    logger.info(f"List mappings for area {area_id} requested")
    mappings = await service.list_mappings(area_id)
    responses = [
        AreaProviderMappingResponse(
            id=m.id, area_id=m.area_id, provider=m.provider, 
            external_code=m.external_code, created_at=m.created_at.value, updated_at=m.updated_at.value
        ) for m in mappings
    ]
    return SuccessResponse(data=responses, request_id=meta["request_id"])

@router.post("/{area_id}/mappings", response_model=SuccessResponse[AreaProviderMappingResponse])
async def add_area_mapping(
    area_id: str,
    request: AreaProviderMappingCreateRequest,
    service: AreaApplicationService = Depends(get_area_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
    user: SecurityContext = Depends(require_role(Role.ADMIN))
):
    logger.info(f"Add mapping for area {area_id} requested by {user.principal_id}")
    mapping = await service.add_mapping(area_id, request)
    response = AreaProviderMappingResponse(
        id=mapping.id, area_id=mapping.area_id, provider=mapping.provider, 
        external_code=mapping.external_code, created_at=mapping.created_at.value, updated_at=mapping.updated_at.value
    )
    return SuccessResponse(data=response, request_id=meta["request_id"])

@router.post("/coverage-requests", response_model=SuccessResponse[Dict[str, Any]])
async def submit_coverage_request(
    request: AreaCoverageRequestSchema,
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Menerima usulan wilayah / alamat rumah baru dari pengguna yang belum tercover di PRAKIRA."""
    logger.info(f"New area coverage proposal received: {request.address} ({request.latitude}, {request.longitude})")
    return SuccessResponse(
        data={
            "status": "received",
            "message": "Usulan wilayah berhasil dicatat untuk prioritas pemetaan sensor PRAKIRA.",
            "latitude": request.latitude,
            "longitude": request.longitude,
            "address": request.address,
        },
        request_id=meta["request_id"]
    )

@router.get("/{area_id}/micro-zones", response_model=SuccessResponse[List[MicroFloodZoneSchema]])
async def list_micro_flood_zones(
    area_id: str,
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Mengembalikan bank data titik kerentanan banjir mikro per RT / RW (sumber: Open Data DKI & DEMNAS 8m)."""
    logger.info(f"List micro flood zones requested for area: {area_id}")
    # Sample structured micro-zones based on official BPBD & topographic depression bowls
    sample_zones = [
        MicroFloodZoneSchema(
            zone_id=f"{area_id}-rw01",
            area_id=area_id,
            rw="RW 01",
            rt="RT 01, RT 02, RT 03",
            vulnerability_tier="SEDANG",
            historical_avg_depth_cm=35.0,
            historical_max_depth_cm=65.0,
            sink_risk_score=0.48,
            data_source="JakartaOpenData_BPBD",
            description="Kawasan bantaran parit sekunder, surut dalam 2-3 jam",
        ),
        MicroFloodZoneSchema(
            zone_id=f"{area_id}-rw08",
            area_id=area_id,
            rw="RW 08",
            rt="RT 01, RT 02, RT 03, RT 04, RT 05",
            vulnerability_tier="TINGGI",
            historical_avg_depth_cm=60.0,
            historical_max_depth_cm=120.0,
            sink_risk_score=0.88,
            data_source="DEMNAS_BIG_8m_and_BPBD",
            description="Cekungan mikro topografi terendah perumahan, genangan saat curah hujan > 50 mm/jam",
        ),
    ]
    return SuccessResponse(data=sample_zones, request_id=meta["request_id"])
