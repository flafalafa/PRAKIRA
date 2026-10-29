from datetime import datetime, timezone
import pytest
from app.domain.entities.area import Area, AreaStatus
from app.domain.value_objects.geography import Coordinate, Latitude, Longitude, AreaCode
from app.api.v1.mappers.area_mapper import AreaMapper

def test_area_to_response_mapper():
    coordinate = Coordinate(latitude=Latitude(value=-6.2), longitude=Longitude(value=106.8))
    area = Area(
        id="area_123",
        name="Pondok Kacang",
        code=AreaCode(value="PK-001"),
        province="Banten",
        city="Tangerang Selatan",
        district="Pondok Aren",
        village="Pondok Kacang Prima",
        postal_code="15224",
        status=AreaStatus.ACTIVE,
        center_coordinate=coordinate,
        elevation=15.0,
        area_size=5.0
    )
    
    resp = AreaMapper.to_response(area)
    assert resp.area_id == "area_123"
    assert resp.area_name == "Pondok Kacang"
    assert resp.status == "ACTIVE"
    assert resp.location is not None
    assert resp.location.latitude == -6.2
    assert resp.location.longitude == 106.8

