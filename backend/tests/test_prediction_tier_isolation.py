"""Unit tests for R-13 engine_tier/effective_tier persistence and siren isolation."""
from datetime import datetime, timedelta, timezone
import pytest
import pytest_asyncio
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.domain.entities.alert import AlertLevel
from app.domain.entities.flood_prediction import (
    FloodPrediction,
    PredictionStatus,
    RiskLevel,
    risk_level_to_tier,
)
from app.domain.services.alert_rule_service import AlertRuleService
from app.domain.value_objects.analysis import PredictionConfidence, RiskScore
from app.domain.value_objects.core import TimestampUTC
from app.persistence.base import Base
from app.persistence.repositories.prediction_repository import SQLPredictionRepository


def _make_prediction(
    *,
    risk_level: RiskLevel,
    risk_score: float,
    engine_tier: str | None = None,
    effective_tier: str | None = None,
) -> FloodPrediction:
    now = datetime.now(timezone.utc)
    return FloodPrediction(
        prediction_code=f"PRED-{risk_level.value}",
        area_id="area-pkp",
        prediction_time=TimestampUTC(value=now),
        forecast_start=TimestampUTC(value=now),
        forecast_end=TimestampUTC(value=now + timedelta(hours=3)),
        prediction_source="test",
        prediction_method="test",
        risk_score=RiskScore(value=risk_score),
        confidence_score=PredictionConfidence(value=0.85),
        recommended_action="Pantau kondisi.",
        risk_level=risk_level,
        engine_tier=engine_tier,
        effective_tier=effective_tier,
        status=PredictionStatus.GENERATED,
    )


@pytest_asyncio.fixture
async def pred_session():
    engine = create_async_engine("sqlite+aiosqlite:///:memory:", echo=False)
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)

    factory = async_sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)
    async with factory() as session:
        yield session
    await engine.dispose()


@pytest.mark.asyncio
async def test_engine_and_effective_tier_saved_separately(pred_session: AsyncSession):
    repo = SQLPredictionRepository(pred_session)
    pred = _make_prediction(
        risk_level=RiskLevel.LOW,
        risk_score=25.0,
        engine_tier="RENDAH",
        effective_tier="WASPADA",
    )
    saved = await repo.save(pred)
    await pred_session.commit()

    loaded = await repo.find_by_id(saved.id)
    assert loaded is not None
    assert loaded.engine_tier == "RENDAH"
    assert loaded.effective_tier == "WASPADA"


def test_siren_and_alert_rule_never_trigger_from_effective_tier():
    # Even if effective_tier is bumped to BAHAYA, engine_tier RENDAH MUST NOT trigger an alert/siren
    pred = _make_prediction(
        risk_level=RiskLevel.LOW,
        risk_score=25.0,
        engine_tier="RENDAH",
        effective_tier="BAHAYA",
    )
    assert AlertRuleService.evaluate(pred) is None

    # Engine HIGH -> BAHAYA triggers DANGER alert with engine_tier in explanation
    high_pred = _make_prediction(
        risk_level=RiskLevel.HIGH,
        risk_score=75.0,
        engine_tier=risk_level_to_tier(RiskLevel.HIGH),
        effective_tier="BAHAYA",
    )
    alert = AlertRuleService.evaluate(high_pred)
    assert alert is not None
    assert alert.alert_level == AlertLevel.DANGER
    assert "Engine tier: BAHAYA" in alert.explanation["primary_risk_factors"]
