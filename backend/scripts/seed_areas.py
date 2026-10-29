"""Seed Script for Initial Areas."""
import asyncio
import logging
from app.core.logging_config import setup_enterprise_logging

setup_enterprise_logging()
logger = logging.getLogger(__name__)

from app.persistence.lifecycle import session_lifecycle
from app.persistence.repositories.area_repository import SQLAreaRepository
from app.persistence.repositories.area_mapping_repository import SQLAreaMappingRepository
from app.domain.entities.area import Area, AreaStatus
from app.domain.entities.area_mapping import AreaProviderMapping
from app.domain.value_objects.geography import Coordinate, Latitude, Longitude, AreaCode

async def seed_areas():
    """Seed the initial area configurations required by BMKG mapping."""
    logger.info("Starting area seeding process.")
    
    areas_to_seed = [
        Area(
            id="area-1",
            code=AreaCode(value="JKT-001"),
            name="Jakarta Pusat",
            province="DKI Jakarta",
            city="Jakarta Pusat",
            district="Menteng",
            village="Menteng",
            postal_code="10310",
            center_coordinate=Coordinate(latitude=Latitude(value=-6.1944), longitude=Longitude(value=106.8229)),
            elevation=5.0,
            area_size=10.0,
            status=AreaStatus.ACTIVE
        ),
        Area(
            id="area-2",
            code=AreaCode(value="JKT-002"),
            name="Jakarta Selatan",
            province="DKI Jakarta",
            city="Jakarta Selatan",
            district="Kebayoran Baru",
            village="Senayan",
            postal_code="12190",
            center_coordinate=Coordinate(latitude=Latitude(value=-6.2333), longitude=Longitude(value=106.8000)),
            elevation=10.0,
            area_size=15.0,
            status=AreaStatus.ACTIVE
        )
    ]
    
    async with session_lifecycle() as session:
        repo = SQLAreaRepository(session)
        mapping_repo = SQLAreaMappingRepository(session)
        
        for area in areas_to_seed:
            exists = await repo.exists(area.id)
            if not exists:
                logger.info(f"Seeding area {area.id} ({area.name})")
                await repo.save(area)
            else:
                logger.info(f"Area {area.id} already exists. Skipping.")
                
        # Seed BMKG mapping for area-1
        mapping_exists = await mapping_repo.find_by_area_and_provider("area-1", "BMKG")
        if not mapping_exists:
            logger.info("Seeding BMKG mapping for area-1")
            mapping = AreaProviderMapping.create(
                area_id="area-1",
                provider="BMKG",
                external_code="31.71.06.1001"
            )
            await mapping_repo.save(mapping)
        else:
            logger.info("BMKG mapping for area-1 already exists. Skipping.")
                
        # Commit the transaction because save() only flushes
        await session.commit()
                
    logger.info("Area seeding completed successfully.")

if __name__ == "__main__":
    asyncio.run(seed_areas())
