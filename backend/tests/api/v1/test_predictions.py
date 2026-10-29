import pytest
from datetime import datetime, timezone
from app.domain.entities.flood_prediction import FloodPrediction as Prediction, RiskLevel, PredictionStatus
from app.domain.value_objects.core import TimestampUTC
from app.domain.value_objects.analysis import RiskScore, PredictionConfidence
from app.api.v1.mappers.prediction_mapper import PredictionMapper

def test_prediction_mapper_to_response():
    now = datetime.now(timezone.utc)
    ts = TimestampUTC(value=now)
    pred = Prediction(
        id="pred_123",
        prediction_code="PRD-123",
        area_id="area_123",
        prediction_time=ts,
        forecast_start=ts,
        forecast_end=ts,
        prediction_source="AI_MODEL",
        prediction_method="ENSEMBLE",
        risk_score=RiskScore(value=75.5),
        confidence_score=PredictionConfidence(value=0.85),
        recommended_action="Prepare sandbags",
        risk_level=RiskLevel.HIGH,
        status=PredictionStatus.VALIDATED,
        created_at=ts
    )
    
    resp = PredictionMapper.to_response(pred)
    assert resp.prediction_id == "pred_123"
    assert resp.risk_level == "HIGH"
    assert resp.risk_score == 75.5
    assert resp.confidence == 0.85
    assert resp.prediction_status == "VALIDATED"

def test_prediction_mapper_to_summary():
    now = datetime.now(timezone.utc)
    ts = TimestampUTC(value=now)
    pred = Prediction(
        id="pred_123",
        prediction_code="PRD-123",
        area_id="area_123",
        prediction_time=ts,
        forecast_start=ts,
        forecast_end=ts,
        prediction_source="AI_MODEL",
        prediction_method="ENSEMBLE",
        risk_score=RiskScore(value=90.0),
        confidence_score=PredictionConfidence(value=0.90),
        recommended_action="Evacuate now",
        risk_level=RiskLevel.EXTREME,
        status=PredictionStatus.VALIDATED,
        created_at=ts
    )
    
    resp = PredictionMapper.to_summary_response(pred)
    assert resp.prediction_id == "pred_123"
    assert resp.risk_level == "EXTREME"
    assert not hasattr(resp, "explanation")

def test_prediction_mapper_to_flood_status():
    now = datetime.now(timezone.utc)
    ts = TimestampUTC(value=now)
    pred = Prediction(
        id="pred_123",
        prediction_code="PRD-123",
        area_id="area_123",
        prediction_time=ts,
        forecast_start=ts,
        forecast_end=ts,
        prediction_source="AI_MODEL",
        prediction_method="ENSEMBLE",
        risk_score=RiskScore(value=45.0),
        confidence_score=PredictionConfidence(value=0.70),
        recommended_action="Stay alert",
        risk_level=RiskLevel.MEDIUM,
        status=PredictionStatus.VALIDATED,
        created_at=ts
    )
    
    resp = PredictionMapper.to_flood_status(pred, "Pondok Kacang")
    assert resp.area_id == "area_123"
    assert resp.area_name == "Pondok Kacang"
    assert resp.current_risk_level == "MEDIUM"

