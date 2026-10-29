"""Alert API Mapper — maps from real Alert domain entity to API schemas."""
from app.api.v1.schemas.alert import AlertResponse, AlertDetailResponse, AlertExplanation
from app.domain.entities.alert import Alert


class AlertMapper:
    @staticmethod
    def to_response(alert: Alert) -> AlertResponse:
        return AlertResponse(
            alert_id=alert.id,
            area_id=alert.area_id,
            alert_level=alert.alert_level.value if hasattr(alert.alert_level, "value") else str(alert.alert_level),
            risk_score=alert.risk_score,
            confidence=alert.confidence,
            prediction_id=alert.prediction_id,
            title=alert.title,
            message=alert.message,
            recommendation=alert.recommendation,
            issued_at=alert.issued_at,
            updated_at=alert.updated_at,
            expires_at=alert.expires_at,
            estimated_arrival_time=None,  # Not yet available in MVP Alert entity
            alert_status=alert.status.value if hasattr(alert.status, "value") else str(alert.status),
        )

    @staticmethod
    def to_detail_response(alert: Alert) -> AlertDetailResponse:
        explanation_data = alert.explanation or {}
        explanation = AlertExplanation(
            primary_risk_factors=explanation_data.get("primary_risk_factors", []),
            supporting_observations=explanation_data.get("supporting_observations", []),
            triggered_rules=explanation_data.get("triggered_rules", []),
            confidence_explanation=explanation_data.get("confidence_explanation", ""),
            missing_data=explanation_data.get("missing_data", []),
        )

        return AlertDetailResponse(
            alert_id=alert.id,
            area_id=alert.area_id,
            alert_level=alert.alert_level.value if hasattr(alert.alert_level, "value") else str(alert.alert_level),
            risk_score=alert.risk_score,
            confidence=alert.confidence,
            prediction_id=alert.prediction_id,
            title=alert.title,
            message=alert.message,
            recommendation=alert.recommendation,
            issued_at=alert.issued_at,
            updated_at=alert.updated_at,
            expires_at=alert.expires_at,
            estimated_arrival_time=None,
            alert_status=alert.status.value if hasattr(alert.status, "value") else str(alert.status),
            explanation=explanation,
        )
