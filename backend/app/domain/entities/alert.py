"""Alert Domain Entity."""
import uuid
from enum import Enum
from typing import Optional, Dict, Any
from dataclasses import dataclass, field
from datetime import datetime, timezone


class AlertLevel(str, Enum):
    WARNING = "WARNING"
    DANGER = "DANGER"
    EMERGENCY = "EMERGENCY"


class AlertStatus(str, Enum):
    ACTIVE = "ACTIVE"
    RESOLVED = "RESOLVED"


@dataclass
class Alert:
    """
    Alert Domain Entity.

    Represents a real, operational flood alert derived from a FloodPrediction.
    Lifecycle: ACTIVE → RESOLVED when risk recovers.
    """
    id: str
    area_id: str
    prediction_id: str
    alert_level: AlertLevel
    status: AlertStatus
    title: str
    message: str
    recommendation: Optional[str]
    risk_score: float
    confidence: Optional[float]
    explanation: Dict[str, Any]
    issued_at: datetime
    updated_at: datetime
    expires_at: Optional[datetime] = None
    resolved_at: Optional[datetime] = None

    @classmethod
    def create(
        cls,
        area_id: str,
        prediction_id: str,
        alert_level: AlertLevel,
        title: str,
        message: str,
        recommendation: Optional[str],
        risk_score: float,
        confidence: Optional[float],
        explanation: Optional[Dict[str, Any]] = None,
        expires_at: Optional[datetime] = None,
    ) -> "Alert":
        now = datetime.now(timezone.utc)
        return cls(
            id=str(uuid.uuid4()),
            area_id=area_id,
            prediction_id=prediction_id,
            alert_level=alert_level,
            status=AlertStatus.ACTIVE,
            title=title,
            message=message,
            recommendation=recommendation,
            risk_score=risk_score,
            confidence=confidence,
            explanation=explanation or {},
            issued_at=now,
            updated_at=now,
            expires_at=expires_at,
            resolved_at=None,
        )

    def resolve(self) -> "Alert":
        """Transition alert to RESOLVED status."""
        now = datetime.now(timezone.utc)
        return Alert(
            id=self.id,
            area_id=self.area_id,
            prediction_id=self.prediction_id,
            alert_level=self.alert_level,
            status=AlertStatus.RESOLVED,
            title=self.title,
            message=self.message,
            recommendation=self.recommendation,
            risk_score=self.risk_score,
            confidence=self.confidence,
            explanation=self.explanation,
            issued_at=self.issued_at,
            updated_at=now,
            expires_at=self.expires_at,
            resolved_at=now,
        )

    def is_active(self) -> bool:
        return self.status == AlertStatus.ACTIVE
