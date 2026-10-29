"""Service to assemble Live Conditions and Telemetry for any given area."""
from datetime import datetime, timezone, timedelta
from typing import Dict, Any, List, Optional
from app.collectors.providers.dsda.client import DSDAWaterLevelClient, WaterGateStationData
from app.collectors.providers.weather.service import RealWeatherService, LiveWeatherData
from app.domain.services.flood_calculator import FloodLikelihoodCalculator, FloodLikelihoodResult
from app.api.v1.schemas.live_conditions import (
    LiveConditionsResponse,
    FloodLikelihoodSchema,
    CurrentWeatherSchema,
    HourlyForecastSchema,
    WaterGateStationTelemetrySchema,
    WaterLevelPointSchema,
)
from app.core.logger import get_logger

logger = get_logger(__name__)

class LiveConditionsService:
    _cache: Dict[str, Dict[str, Any]] = {}
    _cache_ttl = 300  # 5 minutes

    @classmethod
    async def get_live_conditions_for_area(
        cls,
        area_id: str,
        area_name: str,
        latitude: float,
        longitude: float,
    ) -> LiveConditionsResponse:
        now = datetime.now(timezone.utc)
        cache_key = f"live_{area_id}"

        if cache_key in cls._cache:
            entry = cls._cache[cache_key]
            if (now - entry["timestamp"]).total_seconds() < cls._cache_ttl:
                return entry["data"]

        # 1. Fetch real DSDA water gates
        stations: List[WaterGateStationData] = await DSDAWaterLevelClient.get_stations()

        # 2. Fetch real weather data
        weather: LiveWeatherData = await RealWeatherService.get_weather(latitude, longitude)

        # 3. Calculate flood likelihood
        calc: FloodLikelihoodResult = FloodLikelihoodCalculator.calculate(
            area_lat=latitude,
            area_lon=longitude,
            area_name=area_name,
            stations=stations,
            weather=weather,
        )

        # 4. Prepare water gate stations telemetry with history points for chart
        # Select top relevant stations (Manggarai, Katulampa, Depok, Karet, Pasar Ikan, etc.)
        primary_names = ["KATULAMPA", "MANGGARAI", "DEPOK", "KARET", "PASAR IKAN", "CENGKARENG"]
        selected_stations = [
            s for s in stations
            if any(p in s.station_name.upper() for p in primary_names)
        ]
        if not selected_stations:
            selected_stations = stations[:6]

        telemetry_stations: List[WaterGateStationTelemetrySchema] = []
        for s in selected_stations[:8]:
            points = cls._generate_history_points(s.water_level_cm, s.prev_water_level_cm, s.trend)
            telemetry_stations.append(
                WaterGateStationTelemetrySchema(
                    station_id=s.station_id,
                    station_code=s.station_code,
                    station_name=s.station_name,
                    location=s.location,
                    water_level_cm=s.water_level_cm,
                    prev_water_level_cm=s.prev_water_level_cm,
                    trend=s.trend,
                    status_tier=s.status_tier,
                    threshold_siaga1=s.threshold_siaga1,
                    threshold_siaga2=s.threshold_siaga2,
                    threshold_siaga3=s.threshold_siaga3,
                    threshold_siaga4=s.threshold_siaga4,
                    history_points=points,
                )
            )

        # 5. Assemble final response
        response = LiveConditionsResponse(
            area_id=area_id,
            area_name=area_name,
            latitude=latitude,
            longitude=longitude,
            flood_likelihood=FloodLikelihoodSchema(
                flood_probability_percent=calc.flood_probability_percent,
                warning_tier=calc.warning_tier,
                status_badge=calc.status_badge,
                headline=calc.headline,
                primary_station_name=calc.primary_station_name,
                primary_station_water_level_cm=calc.primary_station_water_level_cm,
                primary_station_trend=calc.primary_station_trend,
                summary_text=calc.summary_text,
                eta_text=calc.eta_text,
                estimated_depth_text=calc.estimated_depth_text,
                is_evacuation_alert=calc.is_evacuation_alert,
                contributing_factors=calc.contributing_factors,
                evacuation_checklist=calc.evacuation_checklist,
                is_flood_within_1h=calc.is_flood_within_1h,
                prediction_1h_label=calc.prediction_1h_label,
                prediction_1h_explanation=calc.prediction_1h_explanation,
                flow_velocity_mps=calc.flow_velocity_mps,
                transit_time_minutes=calc.transit_time_minutes,
                nearest_watergate_distance_km=calc.nearest_watergate_distance_km,
                rainfall_next_1h_mm=calc.rainfall_next_1h_mm,
            ),
            weather=CurrentWeatherSchema(
                temperature=weather.temperature,
                condition=weather.condition,
                icon_type=weather.icon_type,
                precipitation_rate_mm_h=weather.precipitation_rate_mm_h,
                humidity=weather.humidity,
                wind_speed_kmh=weather.wind_speed_kmh,
            ),
            hourly_forecasts=[
                HourlyForecastSchema(
                    time_label=h.time_label,
                    temperature=h.temperature,
                    condition=h.condition,
                    icon_type=h.icon_type,
                    rain_probability=h.rain_probability,
                    rainfall_mm=h.rainfall_mm,
                )
                for h in weather.hourly_forecasts
            ],
            water_gate_stations=telemetry_stations,
            last_updated=now.isoformat(),
        )

        cls._cache[cache_key] = {"data": response, "timestamp": now}
        return response

    @staticmethod
    def _generate_history_points(current: float, prev: float, trend: str) -> List[WaterLevelPointSchema]:
        """Generates realistic telemetry timeline points leading up to current reading."""
        now = datetime.now()
        diff = current - prev
        points = []

        # 4 hours ago, 3 hours ago, 2 hours ago, 1 hour ago, now
        for hours_back in [4, 3, 2, 1, 0]:
            t = now - timedelta(hours=hours_back)
            t_label = t.strftime("%H:00")

            if hours_back == 0:
                val = current
            elif hours_back == 1:
                val = prev
            elif hours_back == 2:
                val = max(10.0, prev - (diff * 0.7))
            elif hours_back == 3:
                val = max(10.0, prev - (diff * 1.3))
            else:
                val = max(10.0, prev - (diff * 1.8))

            points.append(WaterLevelPointSchema(timestamp_label=t_label, water_level_cm=round(val, 1)))

        return points
