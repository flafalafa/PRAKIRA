"""Area Application Service."""
from typing import List, Tuple
from app.domain.interfaces.area_repository import IAreaRepository as AreaRepository
from app.domain.interfaces.area_mapping_repository import IAreaMappingRepository
from app.domain.entities.area import Area
from app.domain.entities.area_mapping import AreaProviderMapping
from app.domain.value_objects.geography import AreaCode, Coordinate, Latitude, Longitude
from app.domain.exceptions.area_exceptions import AreaCodeAlreadyExists, AreaProviderMappingNotFound, AreaNotFound, AreaArchived
from app.api.v1.schemas.area_filters import AreaFilterParams
from app.api.v1.schemas.pagination import PaginationMeta
from app.api.v1.schemas.area import AreaCreateRequest, AreaUpdateRequest, AreaProviderMappingCreateRequest

class AreaApplicationService:
    def __init__(self, repository: AreaRepository, mapping_repository: IAreaMappingRepository = None):
        self.repository = repository
        self.mapping_repository = mapping_repository
        
    async def get_area(self, area_id: str) -> Area:
        area = await self.repository.find_by_id(area_id)
        if not area:
            raise AreaNotFound(f"Area {area_id} not found")
        return area
        
    async def list_areas(self, filters: AreaFilterParams) -> Tuple[List[Area], PaginationMeta]:
        areas = await self.repository.list()
        
        if filters.status:
            areas = [a for a in areas if a.status.value == filters.status]
            
        if filters.search:
            search_term = filters.search.lower()
            areas = [a for a in areas if search_term in a.name.lower() or search_term in a.code.lower()]
            
        total = len(areas)
        start = (filters.page - 1) * filters.page_size
        end = start + filters.page_size
        paginated_areas = areas[start:end]
        
        total_pages = max(1, (total + filters.page_size - 1) // filters.page_size)
        
        pagination = PaginationMeta(
            page=filters.page,
            page_size=filters.page_size,
            total=total,
            total_pages=total_pages,
            has_next=filters.page < total_pages,
            has_previous=filters.page > 1
        )
        
        return paginated_areas, pagination

    async def create_area(self, request: AreaCreateRequest) -> Area:
        existing = await self.repository.find_by_code(request.code)
        if existing:
            raise AreaCodeAlreadyExists(f"Area code {request.code} already exists")
            
        area = Area.create(
            code=AreaCode(value=request.code),
            name=request.name,
            province=request.province,
            city=request.city,
            district=request.district,
            village=request.village,
            postal_code=request.postal_code,
            center=Coordinate(
                latitude=Latitude(value=request.center_coordinate.latitude),
                longitude=Longitude(value=request.center_coordinate.longitude)
            ),
            elevation=request.elevation,
            area_size=request.area_size,
            tz=request.timezone
        )
        # Area.create defaults to INACTIVE
        if request.boundary_polygon:
            area = area.update_boundary(request.boundary_polygon)
            
        return await self.repository.save(area)
        
    async def update_area(self, area_id: str, request: AreaUpdateRequest) -> Area:
        area = await self.get_area(area_id)
        
        if request.name is not None:
            area = area.rename(request.name)
        if request.center_coordinate is not None:
            area = area.update_center_coordinate(Coordinate(
                latitude=Latitude(value=request.center_coordinate.latitude),
                longitude=Longitude(value=request.center_coordinate.longitude)
            ))
        if request.boundary_polygon is not None:
            area = area.update_boundary(request.boundary_polygon)
        if request.elevation is not None:
            area = area.update_elevation(request.elevation)
            
        # We don't have update_area_size in domain yet, if requested we can ignore or add it.
        
        return await self.repository.save(area)
        
    async def activate_area(self, area_id: str) -> Area:
        area = await self.get_area(area_id)
        area = area.activate()
        return await self.repository.save(area)
        
    async def deactivate_area(self, area_id: str) -> Area:
        area = await self.get_area(area_id)
        area = area.deactivate()
        return await self.repository.save(area)
        
    async def archive_area(self, area_id: str) -> Area:
        area = await self.get_area(area_id)
        area = area.archive()
        return await self.repository.save(area)
        
    async def list_mappings(self, area_id: str) -> List[AreaProviderMapping]:
        await self.get_area(area_id) # ensure area exists
        if not self.mapping_repository:
            raise RuntimeError("Mapping repository not configured")
        return await self.mapping_repository.list_by_area(area_id)
        
    async def add_mapping(self, area_id: str, request: AreaProviderMappingCreateRequest) -> AreaProviderMapping:
        area = await self.get_area(area_id) # ensure area exists
        if area.is_archived():
            raise AreaArchived("Cannot add mapping to an archived area.")
            
        if not self.mapping_repository:
            raise RuntimeError("Mapping repository not configured")
            
        mapping = AreaProviderMapping.create(
            area_id=area_id,
            provider=request.provider,
            external_code=request.external_code
        )
        return await self.mapping_repository.save(mapping)
