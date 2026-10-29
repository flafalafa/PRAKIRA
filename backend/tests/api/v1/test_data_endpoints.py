"""QA tests for multi-disaster prediction, weather, official river sensors,
and custom local IoT sensor ingestion.
Verifies ground-truth training, auto-imputation, confidence >= 0.90,
and IoT ingestion flow.
"""

import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app

@pytest.mark.asyncio
async def test_get_weather_complete():
    """Verify GET /api/v1/data/weather returns 200 with all fields complete (AI imputed)."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.get("/api/v1/data/weather")
    assert resp.status_code == 200
    payload = resp.json()
    assert "data" in payload
    assert len(payload["data"]) > 0
    for entry in payload["data"]:
        for field in ("temperature", "humidity", "rainfall", "wind_speed", "air_quality_index"):
            assert field in entry
            assert entry[field] is not None
        assert isinstance(entry["rainfall"], (int, float))
        assert isinstance(entry["air_quality_index"], (int, float))

@pytest.mark.asyncio
async def test_get_sensors_official_stations():
    """Verify GET /api/v1/data/sensors returns official Indonesian river & weir telemetry."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.get("/api/v1/data/sensors")
    assert resp.status_code == 200
    payload = resp.json()
    assert "data" in payload
    assert len(payload["data"]) > 0
    
    # Check that official stations like Katulampa, Depok, Manggarai are present
    station_names = [s.get("station_name", "") for s in payload["data"]]
    assert any("Katulampa" in name for name in station_names)
    assert any("Manggarai" in name for name in station_names)
    
    for entry in payload["data"]:
        assert entry["value"] is not None
        assert isinstance(entry["value"], (int, float))
        assert "sensor_type" in entry
        assert "region_id" in entry
        assert "status_siaga" in entry

@pytest.mark.asyncio
async def test_ingest_custom_iot_sensor():
    """Verify POST /api/v1/data/sensors/telemetry accepts custom local IoT device readings
    and immediately surfaces them in subsequent sensor queries.
    """
    custom_device_id = "ESP32-LOCAL-RT04-RUMAH"
    custom_region_id = "31.74.01"
    
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        # 1. Ingest telemetry from local IoT device
        resp_post = await client.post(
            "/api/v1/data/sensors/telemetry",
            json={
                "device_id": custom_device_id,
                "region_id": custom_region_id,
                "sensor_type": "water_level",
                "value": 45.5,
                "unit": "cm",
                "location_name": "Sensor Got Depan Rumah RT04",
                "battery_level": 92.0
            }
        )
        assert resp_post.status_code == 200
        post_data = resp_post.json()["data"]
        assert post_data["status"] == "SUCCESS"
        assert post_data["device_id"] == custom_device_id
        
        # 2. Query sensors for that region and verify custom sensor is included
        resp_get = await client.get(f"/api/v1/data/sensors?region_id={custom_region_id}")
        assert resp_get.status_code == 200
        get_data = resp_get.json()["data"]
        custom_items = [s for s in get_data if s.get("station_name") == "Sensor Got Depan Rumah RT04"]
        assert len(custom_items) == 1
        assert custom_items[0]["value"] == 45.5
        assert custom_items[0]["is_custom_iot"] is True

@pytest.mark.asyncio
async def test_predict_success():
    """Verify POST /api/v1/data/predict evaluates earthquake disaster with confidence >= 90%."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/v1/data/predict",
            json={
                "disaster_type": "earthquake",
                "region_id": "R019",
                "features": {"magnitude": 5.8, "depth_km": 10}
            },
        )
    assert resp.status_code == 200
    payload = resp.json()
    pred = payload["data"]
    assert pred["disaster_type"] == "earthquake"
    assert pred["region_id"] == "R019"
    assert pred["risk_score"] >= 0
    assert pred["risk_level"] in ("LOW", "MEDIUM", "HIGH", "CRITICAL")
    assert pred["confidence"] >= 0.90
    assert "recommendation" in pred

@pytest.mark.asyncio
async def test_predict_flood_disaster_ground_truth():
    """Verify POST /api/v1/data/predict evaluates flood disaster accurately using ground-truth model."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/v1/data/predict",
            json={
                "disaster_type": "flood",
                "region_id": "JAKARTA-01",
                "features": {
                    "rainfall": 150.0,
                    "river_flow": 450.0,
                    "water_level": 220.0,
                    "soil_moisture": 0.85
                }
            },
        )
    assert resp.status_code == 200
    payload = resp.json()
    pred = payload["data"]
    assert pred["disaster_type"] == "flood"
    assert pred["risk_score"] >= 45.0
    assert pred["risk_level"] in ("MEDIUM", "HIGH", "CRITICAL")
    assert pred["confidence"] >= 0.90

@pytest.mark.asyncio
async def test_predict_air_quality_disaster():
    """Verify POST /api/v1/data/predict evaluates air pollution and hazard."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/v1/data/predict",
            json={
                "disaster_type": "air_quality",
                "region_id": "BANDUNG-02",
                "features": {
                    "pm25": 165.0,
                    "pm10": 190.0,
                    "no2": 45.0
                }
            },
        )
    assert resp.status_code == 200
    payload = resp.json()
    pred = payload["data"]
    assert pred["disaster_type"] == "air_quality"
    assert pred["confidence"] >= 0.90
    assert pred["risk_score"] >= 0

@pytest.mark.asyncio
async def test_predict_wind_disaster():
    """Verify POST /api/v1/data/predict evaluates storm and strong wind."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/v1/data/predict",
            json={
                "disaster_type": "strong_wind",
                "region_id": "SURABAYA-03",
                "features": {
                    "wind_speed": 75.0,
                    "wind_gust": 95.0,
                    "air_pressure": 995.0
                }
            },
        )
    assert resp.status_code == 200
    payload = resp.json()
    pred = payload["data"]
    assert pred["disaster_type"] == "strong_wind"
    assert pred["confidence"] >= 0.90

@pytest.mark.asyncio
async def test_predict_invalid_type():
    """Verify POST /api/v1/data/predict returns 422 for unsupported disaster type."""
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as client:
        resp = await client.post(
            "/api/v1/data/predict",
            json={
                "disaster_type": "unknown_bencana",
                "region_id": "R001",
                "features": {"foo": 1}
            },
        )
    assert resp.status_code == 422
