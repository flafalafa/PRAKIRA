"""Alert Persistence Mapper — domain <-> ORM model conversion."""
from app.domain.entities.alert import Alert, AlertLevel, AlertStatus
from app.persistence.models.alert import AlertModel


class AlertPersistenceMapper:
    """Bidirectional mapper between Alert domain entity and AlertModel ORM model."""

    @staticmethod
    def to_model(alert: Alert) -> AlertModel:
        """Convert an Alert domain entity to an AlertModel ORM instance."""
        model = AlertModel()
        model.id = alert.id
        model.area_id = alert.area_id
        model.prediction_id = alert.prediction_id
        model.alert_level = alert.alert_level
        model.status = alert.status
        model.title = alert.title
        model.message = alert.message
        model.recommendation = alert.recommendation
        model.risk_score = alert.risk_score
        model.confidence = alert.confidence
        model.explanation = alert.explanation or {}
        model.issued_at = alert.issued_at
        model.expires_at = alert.expires_at
        model.resolved_at = alert.resolved_at
        return model

    @staticmethod
    def to_domain(model: AlertModel) -> Alert:
        """Convert an AlertModel ORM instance to an Alert domain entity."""
        return Alert(
            id=model.id,
            area_id=model.area_id,
            prediction_id=model.prediction_id,
            alert_level=AlertLevel(model.alert_level) if isinstance(model.alert_level, str) else model.alert_level,
            status=AlertStatus(model.status) if isinstance(model.status, str) else model.status,
            title=model.title,
            message=model.message,
            recommendation=model.recommendation,
            risk_score=model.risk_score,
            confidence=model.confidence,
            explanation=model.explanation or {},
            issued_at=model.issued_at,
            updated_at=model.updated_at,
            expires_at=model.expires_at,
            resolved_at=model.resolved_at,
        )
