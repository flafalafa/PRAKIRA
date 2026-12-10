"""Unit tests for R-14 LiveConditionsService corroborated report overlay (Appendix A3.6)."""
from datetime import datetime, timezone
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.v1.schemas.live_conditions import (
    CurrentWeatherSchema,
    FloodLikelihoodSchema,
    LiveConditionsResponse,
)
from app.api.v1.services.feature_flag_service import FeatureFlagService
from app.api.v1.services.live_conditions_service import LiveConditionsService
from app.persistence.base import Base
from app.persistence.models.area import AreaModel
from app.persistence.models.user import UserModel
from app.persistence.repositories.report_repository import SQLReportRepository


def _base_live_response(engine_tier: str, is_evac: bool = False) -> LiveConditionsResponse:
    return LiveConditionsResponse(
        area_id="area-pkp",
        area_name="Pondok Kacang Prima",
        latitude=-6.2568,
        longitude=106.6871,
        flood_likelihood=FloodLikelihoodSchema(
            flood_probability_percent=15.0,
            warning_tier=engine_tier,
            engine_tier=engine_tier,
            effective_tier=engine_tier,
            status_badge=engine_tier,
            headline="Pantauan kondisi",
            primary_station_name="Manggarai",
            primary_station_water_level_cm=650.0,
            primary_station_trend="STABIL",
            summary_text="Ringkasan",
            eta_text="-",
            estimated_depth_text="0 cm",
            is_evacuation_alert=is_evac,
            contributing_factors=[],
            evacuation_checklist=[],
        ),
        weather=CurrentWeatherSchema(
            temperature=29.0,
            condition="Cerah Berawan",
            icon_type="partly_cloudy",
            precipitation_rate_mm_h=0.0,
            humidity=75,
            wind_speed_kmh=10.0,
        ),
        hourly_forecasts=[],
        water_gate_stations=[],
        last_updated=datetime.now(timezone.utc).isoformat(),
    )


def test_overlay_max_plus_one_tier_never_downgrades_never_siren():
    # RENDAH + level_code 5 -> max +1 tier (WASPADA, NOT BAHAYA), is_evacuation_alert stays False
    res = LiveConditionsService.apply_corroborated_report_overlay(
        _base_live_response("RENDAH", is_evac=False),
        corroborated_count=2,
        max_level_code=5,
    )
    assert res.flood_likelihood.engine_tier == "RENDAH"
    assert res.flood_likelihood.effective_tier == "WASPADA"
    assert res.flood_likelihood.warning_tier == "WASPADA"
    assert res.flood_likelihood.is_evacuation_alert is False
    assert res.flood_likelihood.citizen_report_overlay is not None
    assert res.flood_likelihood.citizen_report_overlay.tier_adjusted is True

    # WASPADA + level_code 3 -> BAHAYA, but is_evacuation_alert stays False
    res_waspada = LiveConditionsService.apply_corroborated_report_overlay(
        _base_live_response("WASPADA", is_evac=False),
        corroborated_count=1,
        max_level_code=3,
    )
    assert res_waspada.flood_likelihood.engine_tier == "WASPADA"
    assert res_waspada.flood_likelihood.effective_tier == "BAHAYA"
    assert res_waspada.flood_likelihood.is_evacuation_alert is False

    # BAHAYA + level_code 0 (Kering) -> NEVER downgrades
    res_bahaya = LiveConditionsService.apply_corroborated_report_overlay(
        _base_live_response("BAHAYA", is_evac=True),
        corroborated_count=3,
        max_level_code=0,
    )
    assert res_bahaya.flood_likelihood.engine_tier == "BAHAYA"
    assert res_bahaya.flood_likelihood.effective_tier == "BAHAYA"
    assert res_bahaya.flood_likelihood.citizen_report_overlay.tier_adjusted is False


@pytest_asyncio.fixture
async def live_session():
    FeatureFlagService.invalidate_cache()
    LiveConditionsService._cache.clear()
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        session.add_all(
            [
                UserModel(
                    id="u-1",
                    username="u1@prakira.id",
                    email="u1@prakira.id",
                    password_hash="h",
                ),
                AreaModel(
                    id="area-pkp",
                    code="BTN-PKP",
                    name="Pondok Kacang Prima",
                    province="Banten",
                    city="Kota Tangerang Selatan",
                    district="Pondok Aren",
                    village="Pondok Kacang Barat",
                    postal_code="15226",
                    latitude=-6.2568,
                    longitude=106.6871,
                    elevation=18.0,
                    area_size=2.5,
                    timezone="Asia/Jakarta",
                    status="ACTIVE",
                ),
            ]
        )
        await session.commit()
        yield session

    FeatureFlagService.invalidate_cache()
    LiveConditionsService._cache.clear()
    await engine.dispose()


@pytest.mark.asyncio
async def test_live_conditions_only_uses_corroborated_when_flag_enabled(
    live_session: AsyncSession,
):
    now = datetime.now(timezone.utc)
    LiveConditionsService._cache["live_area-pkp"] = {
        "data": _base_live_response("RENDAH"),
        "timestamp": now,
    }
    repo = SQLReportRepository(live_session)
    # Create 1 pending (level 4) and 1 corroborated (level 2)
    await repo.create_report(
        user_id="u-1",
        client_report_id="c-pend",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=4,
        trend="rising",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
        prediction_snapshot=None,
    )
    corrob = await repo.create_report(
        user_id="u-1",
        client_report_id="c-corr",
        lat=-6.2568,
        lng=106.6871,
        gps_accuracy_m=10.0,
        location_source="gps",
        area_id="area-pkp",
        nearest_river_id=None,
        level_code=2,
        trend="rising",
        spot_type="street",
        observed_at=now,
        trust_score=0.5,
        prediction_snapshot=None,
    )
    corrob.status = "corroborated"
    await live_session.commit()

    # Flag disabled by default -> no overlay
    res_off = await LiveConditionsService.get_live_conditions_for_area(
        "area-pkp", "Pondok Kacang Prima", -6.2568, 106.6871, session=live_session
    )
    assert res_off.flood_likelihood.effective_tier == "RENDAH"
    assert res_off.flood_likelihood.citizen_report_overlay is None

    # Enable flag -> only corroborated (level 2) applies, raising RENDAH -> WASPADA
    await FeatureFlagService(live_session).update_flag(
        key="citizen_reports_enabled",
        enabled=True,
        scope_area_id=None,
        config={},
        changed_by="admin",
    )
    res_on = await LiveConditionsService.get_live_conditions_for_area(
        "area-pkp", "Pondok Kacang Prima", -6.2568, 106.6871, session=live_session
    )
    assert res_on.flood_likelihood.engine_tier == "RENDAH"
    assert res_on.flood_likelihood.effective_tier == "WASPADA"
    assert res_on.flood_likelihood.citizen_report_overlay.corroborated_count == 1
    assert res_on.flood_likelihood.citizen_report_overlay.max_level_code == 2
