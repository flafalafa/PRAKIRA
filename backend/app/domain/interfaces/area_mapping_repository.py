"""Area Mapping Repository Interface."""
from abc import ABC, abstractmethod
from typing import Optional, List
from app.domain.entities.area_mapping import AreaProviderMapping

class IAreaMappingRepository(ABC):
    """
    Contract for AreaProviderMapping persistence.
    Domain layer depends on this interface.
    """
    
    @abstractmethod
    async def save(self, mapping: AreaProviderMapping) -> AreaProviderMapping:
        pass
        
    @abstractmethod
    async def find_by_id(self, id: str) -> Optional[AreaProviderMapping]:
        pass
        
    @abstractmethod
    async def find_by_area_and_provider(self, area_id: str, provider: str) -> Optional[AreaProviderMapping]:
        pass
        
    @abstractmethod
    async def list_by_area(self, area_id: str) -> List[AreaProviderMapping]:
        pass
        
    @abstractmethod
    async def delete(self, id: str) -> None:
        pass
