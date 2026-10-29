"""Data Router – weather, sensor, prediction, and custom IoT sensor endpoints.
The router provides:
- GET /data/weather & /weather   – returns weather data (with AI imputation for missing values).
- GET /data/sensors & /sensors   – returns sensor data (official river weirs & local IoT sensors).
- POST /data/sensors/telemetry   – ingests custom IoT device telemetry from user's neighborhood.
- POST /data/predict & /predict  – invokes multi-disaster AI model with ground-truth calibration.
"""

from fastapi import APIRouter, Depends, Query, HTTPException, status
from typing import List, Optional, Dict, Any

from app.api.v1.schemas.data import (
    WeatherResponse,
    SensorResponse,
    CustomIoTSensorPayload,
    CustomIoTSensorResponse,
    PredictRequest,
    PredictResponse,
)
from app.api.v1.schemas.response import SuccessResponse
from app.api.v1.dependencies import get_request_metadata
from app.api.v1.services.weather_service import WeatherService, get_weather_service
from app.api.v1.services.sensor_service import SensorService, get_sensor_service
from app.api.v1.services.ai_model_service import AIModelService, get_ai_model_service

router = APIRouter(prefix="/data", tags=["Data"])
root_router = APIRouter(tags=["Data"])

@router.get("/weather", response_model=SuccessResponse[List[WeatherResponse]])
@root_router.get("/weather", response_model=SuccessResponse[List[WeatherResponse]])
async def get_weather(
    region_id: Optional[str] = Query(None),
    weather_srv: WeatherService = Depends(get_weather_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Return weather data for all regions or a specific region.
    Missing fields are imputed by the AI model service.
    """
    data = await weather_srv.get_weather(region_id)
    return SuccessResponse(data=data, request_id=meta["request_id"])

@router.get("/sensors", response_model=SuccessResponse[List[SensorResponse]])
@root_router.get("/sensors", response_model=SuccessResponse[List[SensorResponse]])
async def get_sensors(
    region_id: Optional[str] = Query(None),
    sensor_srv: SensorService = Depends(get_sensor_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Return river and environmental sensor telemetry.
    Includes official stations (Katulampa, Depok, Manggarai) & custom IoT readings.
    """
    data = await sensor_srv.get_sensors(region_id)
    return SuccessResponse(data=data, request_id=meta["request_id"])

@router.post("/sensors/telemetry", response_model=SuccessResponse[CustomIoTSensorResponse])
@root_router.post("/sensors/telemetry", response_model=SuccessResponse[CustomIoTSensorResponse])
async def ingest_iot_telemetry(
    payload: CustomIoTSensorPayload,
    sensor_srv: SensorService = Depends(get_sensor_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Ruang khusus penerimaan telemetri sensor IoT mandiri (ESP32/modem)
    di titik lokasi atau lingkungan pengguna (Rencana Cadangan).
    """
    res = await sensor_srv.ingest_custom_iot_sensor(payload)
    return SuccessResponse(data=res, request_id=meta["request_id"])

@router.post("/predict", response_model=SuccessResponse[PredictResponse])
@root_router.post("/predict", response_model=SuccessResponse[PredictResponse])
async def predict_disaster(
    payload: PredictRequest,
    ai_srv: AIModelService = Depends(get_ai_model_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """Run the multi-disaster AI model (flood, earthquake, wind, air quality, etc.).
    Uses real historical ground-truth training and statistical imputation.
    """
    try:
        result = await ai_srv.predict(payload.disaster_type, payload.features, payload.region_id)
    except ValueError as ve:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=str(ve))
    except Exception as exc:
        raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail=str(exc))
    return SuccessResponse(data=PredictResponse(**result), request_id=meta["request_id"])
