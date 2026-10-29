import pytest
from datetime import datetime, timezone
from app.api.v1.mappers.alert_mapper import AlertMapper
from app.api.v1.mappers.notification_mapper import NotificationMapper

class MockDelivery:
    def __init__(self):
        self.status = "FAILED"
        self.provider_status = "UNAVAILABLE"
        self.timestamp = datetime.now(timezone.utc)
        self.failure_reason = "FCM timeout"
        self.retry_state = "EXHAUSTED"

class MockNotification:
    def __init__(self):
        self.id = "notif_123"
        self.alert_id = "alert_123"
        self.area_id = "area_123"
        self.severity = "WARNING"
        self.title = "Awas Banjir"
        self.message = "Air naik"
        self.priority = "HIGH"
        self.status = "FAILED"
        self.created_at = datetime.now(timezone.utc)
        self.updated_at = datetime.now(timezone.utc)
        self.delivery = MockDelivery()

from app.domain.entities.alert import Alert, AlertLevel, AlertStatus

def _make_mock_alert() -> Alert:
    """Build a real Alert domain entity for mapper testing."""
    return Alert.create(
        area_id="area_123",
        prediction_id="pred_123",
        alert_level=AlertLevel.EMERGENCY,
        title="Evakuasi Segera",
        message="Tanggul jebol",
        recommendation="Evakuasi ke tempat tinggi",
        risk_score=99.0,
        confidence=0.95,
        explanation={
            "primary_risk_factors": ["Tanggul Jebol"],
            "supporting_observations": [],
            "triggered_rules": ["MVP_RULE:EMERGENCY"],
            "confidence_explanation": "Confidence: 95.0%",
            "missing_data": [],
        },
    )

def test_alert_mapper_response():
    alert = _make_mock_alert()
    resp = AlertMapper.to_response(alert)
    assert resp.alert_id == alert.id
    assert resp.alert_level == "EMERGENCY"
    assert resp.alert_status == "ACTIVE"
    # Basic response doesn't have explanation
    assert not hasattr(resp, "explanation")



def test_alert_mapper_detail_response():
    alert = _make_mock_alert()
    resp = AlertMapper.to_detail_response(alert)
    assert resp.alert_id == alert.id
    assert resp.explanation is not None
    assert "Tanggul Jebol" in resp.explanation.primary_risk_factors


def test_notification_mapper_response():
    notif = MockNotification()
    resp = NotificationMapper.to_response(notif)
    assert resp.notification_id == "notif_123"
    assert resp.delivery_summary is not None
    assert resp.delivery_summary.notification_status == "FAILED"
    assert resp.delivery_summary.failure_state == "FCM timeout"
    
    # State separation check: notification failed, but alert was emergency
    # (Verified visually here, though they are separate objects in the test)
