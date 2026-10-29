import pytest
from app.domain.services.flood_calculator import FloodLikelihoodCalculator
from app.collectors.providers.dsda.client import WaterGateStationData
from app.collectors.providers.weather.service import LiveWeatherData

def test_flood_calculator_normal():
    stations = [
        WaterGateStationData(
            station_id=1,
            station_code="PA-MGR",
            station_name="Pintu Air Manggarai",
            location="Jakarta Pusat",
            water_level_cm=600.0,
            prev_water_level_cm=600.0,
            trend="STABIL",
            status_siaga="Status : Normal",
            status_tier="NORMAL",
            threshold_siaga1=950.0,
            threshold_siaga2=850.0,
            threshold_siaga3=750.0,
            threshold_siaga4=600.0,
            latitude=-6.2088,
            longitude=106.8480,
            updated_at="15 Okt 2026 10:00",
        )
    ]
    weather = LiveWeatherData(
        temperature=29.0,
        condition="Cerah Berawan",
        icon_type="partly_cloudy",
        precipitation_rate_mm_h=0.0,
        humidity=70,
        wind_speed_kmh=10.0,
        wind_direction_deg=180,
        hourly_forecasts=[],
        source="Open-Meteo",
        updated_at="2026-10-15T10:00:00Z",
    )
    result = FloodLikelihoodCalculator.calculate(
        area_lat=-6.2088,
        area_lon=106.8480,
        area_name="Jakarta Pusat",
        stations=stations,
        weather=weather,
    )
    assert result.flood_probability_percent <= 30.0
    assert result.status_badge == "STATUS: NORMAL"
    assert result.warning_tier == "RENDAH"

def test_flood_calculator_siaga_warning():
    stations = [
        WaterGateStationData(
            station_id=2,
            station_code="PA-CKR",
            station_name="P.A. Cengkareng Drain",
            location="Jakarta Barat",
            water_level_cm=260.0,
            prev_water_level_cm=250.0,
            trend="NAIK",
            status_siaga="Status : Siaga 3",
            status_tier="SIAGA 3",
            threshold_siaga1=350.0,
            threshold_siaga2=300.0,
            threshold_siaga3=250.0,
            threshold_siaga4=200.0,
            latitude=-6.1488,
            longitude=106.7350,
            updated_at="15 Okt 2026 10:00",
        )
    ]
    weather = LiveWeatherData(
        temperature=27.0,
        condition="Hujan Sedang",
        icon_type="rain_medium",
        precipitation_rate_mm_h=15.0,
        humidity=85,
        wind_speed_kmh=18.0,
        wind_direction_deg=220,
        hourly_forecasts=[],
        source="Open-Meteo",
        updated_at="2026-10-15T10:00:00Z",
    )
    result = FloodLikelihoodCalculator.calculate(
        area_lat=-6.15,
        area_lon=106.73,
        area_name="Cengkareng Barat",
        stations=stations,
        weather=weather,
    )
    assert result.flood_probability_percent >= 50.0
    assert "SIAGA 3" in result.status_badge
    assert result.warning_tier in ["WASPADA", "BAHAYA"]
    assert len(result.contributing_factors) >= 1
