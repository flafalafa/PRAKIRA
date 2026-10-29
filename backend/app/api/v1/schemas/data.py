# backend/app/api/v1/schemas/data.py
"""Schemas for weather, sensor, prediction, and custom IoT sensor endpoints.
These schemas are used by the Data router (`/data`).
"""

from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from datetime import datetime, timezone

class WeatherResponse(BaseModel):
    region_id: str
    temperature: Optional[float] = None
    humidity: Optional[float] = None
    rainfall: Optional[float] = None
    wind_speed: Optional[float] = None
    air_quality_index: Optional[int] = None
    fetched_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class SensorResponse(BaseModel):
    region_id: str
    sensor_type: str
    value: Optional[float] = None
    unit: Optional[str] = None
    station_name: Optional[str] = None
    status_siaga: Optional[str] = None
    is_custom_iot: bool = False
    measured_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class CustomIoTSensorPayload(BaseModel):
    device_id: str = Field(..., description="ID unik alat IoT mikrokontroler (misal: ESP32-RT05-CILANDAK)")
    region_id: str = Field(..., description="Kode wilayah atau kelurahan sensor (misal: 31.74.01)")
    sensor_type: str = Field(..., description="Tipe sensor: water_level, rainfall, soil_moisture, aqi")
    value: float = Field(..., description="Nilai pembacaan sensor")
    unit: str = Field("cm", description="Satuan nilai pembacaan (cm, mm, %, AQI)")
    location_name: Optional[str] = Field(None, description="Nama titik lokasi lokal (misal: Selokan Depan Rumah RT05)")
    battery_level: Optional[float] = Field(None, description="Level baterai alat IoT dalam persen (opsional)")

class CustomIoTSensorResponse(BaseModel):
    status: str
    message: str
    device_id: str
    region_id: str
    recorded_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class PredictRequest(BaseModel):
    disaster_type: str
    region_id: Optional[str] = None
    features: Dict[str, Any] = Field(default_factory=dict)

class PredictResponse(BaseModel):
    disaster_type: str
    region_id: Optional[str] = None
    risk_score: float
    risk_level: str
    confidence: float
    recommendation: Optional[str] = None
    imputed_features: Optional[Dict[str, Any]] = None
    generated_at: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))
