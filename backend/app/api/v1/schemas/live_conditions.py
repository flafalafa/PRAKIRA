"""Pydantic schemas for Live Conditions and Telemetry."""
from pydantic import BaseModel
from typing import List, Optional

class HourlyForecastSchema(BaseModel):
    time_label: str
    temperature: float
    condition: str
    icon_type: str
    rain_probability: int
    rainfall_mm: float

class CurrentWeatherSchema(BaseModel):
    temperature: float
    condition: str
    icon_type: str
    precipitation_rate_mm_h: float
    humidity: int
    wind_speed_kmh: float

class CitizenReportOverlaySchema(BaseModel):
    corroborated_count: int = 0
    max_level_code: Optional[int] = None
    max_level_label: Optional[str] = None
    tier_adjusted: bool = False
    note: Optional[str] = None


class FloodLikelihoodSchema(BaseModel):
    flood_probability_percent: float
    warning_tier: str
    engine_tier: str = "RENDAH"
    effective_tier: str = "RENDAH"
    status_badge: str
    headline: str
    primary_station_name: str
    primary_station_water_level_cm: float
    primary_station_trend: str
    summary_text: str
    eta_text: str
    estimated_depth_text: str
    is_evacuation_alert: bool
    contributing_factors: List[str]
    evacuation_checklist: List[str]
    # 1-Hour AI Prediction & Hydrodynamic Flow Metrics
    is_flood_within_1h: bool = False
    prediction_1h_label: str = "Diprediksi Aman dalam 1 Jam Kedepan"
    prediction_1h_explanation: str = "Debit aliran sungai dan curah hujan terpantau terkendali."
    flow_velocity_mps: float = 1.0
    transit_time_minutes: int = 60
    nearest_watergate_distance_km: float = 0.0
    rainfall_next_1h_mm: float = 0.0
    citizen_report_overlay: Optional[CitizenReportOverlaySchema] = None

class WaterLevelPointSchema(BaseModel):
    timestamp_label: str
    water_level_cm: float

class WaterGateStationTelemetrySchema(BaseModel):
    station_id: int
    station_code: str
    station_name: str
    location: str
    water_level_cm: float
    prev_water_level_cm: float
    trend: str
    status_tier: str
    threshold_siaga1: float
    threshold_siaga2: float
    threshold_siaga3: float
    threshold_siaga4: float
    history_points: List[WaterLevelPointSchema]

class LiveConditionsResponse(BaseModel):
    area_id: str
    area_name: str
    latitude: float
    longitude: float
    flood_likelihood: FloodLikelihoodSchema
    weather: CurrentWeatherSchema
    hourly_forecasts: List[HourlyForecastSchema]
    water_gate_stations: List[WaterGateStationTelemetrySchema]
    last_updated: str
