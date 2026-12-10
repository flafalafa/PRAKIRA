"""Alert Rule Service — Pure domain-level evaluation.

Responsibilities:
- Evaluate a FloodPrediction and determine whether an Alert should be created.
- Return a constructed Alert domain entity OR None.
- Does NOT perform any database queries.
- Does NOT contain FastAPI, SQLAlchemy, or HTTP logic.
"""
from typing import Optional

from app.domain.entities.flood_prediction import (
    FloodPrediction,
    RiskLevel,
    risk_level_to_tier,
)
from app.domain.entities.alert import Alert, AlertLevel
from app.core.logger import get_logger

logger = get_logger(__name__)

# Mapping from RiskLevel to AlertLevel (None = no alert)
_RISK_TO_ALERT_LEVEL: dict = {
    RiskLevel.VERY_LOW: None,
    RiskLevel.LOW: None,
    RiskLevel.MEDIUM: AlertLevel.WARNING,
    RiskLevel.HIGH: AlertLevel.DANGER,
    RiskLevel.VERY_HIGH: AlertLevel.DANGER,
    RiskLevel.EXTREME: AlertLevel.EMERGENCY,
}


class AlertRuleService:
    """
    Domain service that applies MVP alert generation rules to a FloodPrediction.

    Rules:
      VERY_LOW, LOW  → No alert generated.
      MEDIUM         → WARNING alert.
      HIGH, VERY_HIGH → DANGER alert.
      EXTREME        → EMERGENCY alert.
    """

    @staticmethod
    def evaluate(prediction: FloodPrediction) -> Optional[Alert]:
        """
        Evaluate a prediction and return an Alert if one should be created.

        Args:
            prediction: A fully-constructed FloodPrediction domain entity.

        Returns:
            An Alert instance if alert conditions are met, otherwise None.
        """
        # Hard rule (R-13): Siren and emergency push alerts ONLY read engine_tier
        # (never effective_tier, which may reflect corroborated citizen reports).
        engine_tier = prediction.engine_tier or risk_level_to_tier(prediction.risk_level)
        if engine_tier == "RENDAH":
            logger.info(
                f"No alert required for prediction {prediction.id} "
                f"(engine_tier={engine_tier}, area={prediction.area_id})"
            )
            return None

        alert_level = _RISK_TO_ALERT_LEVEL.get(prediction.risk_level)

        if alert_level is None:
            logger.info(
                f"No alert required for prediction {prediction.id} "
                f"(risk_level={prediction.risk_level.value}, area={prediction.area_id})"
            )
            return None

        title, message, recommendation = AlertRuleService._build_content(
            prediction, alert_level
        )

        explanation = {
            "primary_risk_factors": [
                f"Risk score: {prediction.risk_score.value:.1f}",
                f"Risk level: {prediction.risk_level.value}",
                f"Engine tier: {engine_tier}",
            ],
            "supporting_observations": [],
            "triggered_rules": [f"MVP_RULE:{alert_level.value}"],
            "confidence_explanation": (
                f"Confidence: {prediction.confidence_score.value:.1%}"
                if prediction.confidence_score
                else "Confidence not available"
            ),
            "missing_data": [],
        }

        alert = Alert.create(
            area_id=prediction.area_id,
            prediction_id=prediction.id,
            alert_level=alert_level,
            title=title,
            message=message,
            recommendation=recommendation,
            risk_score=prediction.risk_score.value,
            confidence=prediction.confidence_score.value if prediction.confidence_score else None,
            explanation=explanation,
        )

        logger.info(
            f"Alert candidate created: {alert_level.value} for area {prediction.area_id} "
            f"(prediction={prediction.id})"
        )
        return alert

    @staticmethod
    def _build_content(
        prediction: FloodPrediction,
        alert_level: AlertLevel,
    ) -> tuple[str, str, str]:
        """Build title, message and recommendation text from prediction data."""
        risk_score = prediction.risk_score.value
        area_id = prediction.area_id

        if alert_level == AlertLevel.WARNING:
            title = "Flood Watch Advisory"
            message = (
                f"A flood watch advisory has been issued for monitored area {area_id}. "
                f"Current risk score: {risk_score:.1f}. Conditions may deteriorate."
            )
            recommendation = prediction.recommended_action or (
                "Monitor water levels closely. Prepare emergency supplies. "
                "Stay informed via official channels."
            )

        elif alert_level == AlertLevel.DANGER:
            title = "Flood Danger Warning"
            message = (
                f"A flood danger warning is active for monitored area {area_id}. "
                f"Current risk score: {risk_score:.1f}. Flooding conditions are developing."
            )
            recommendation = prediction.recommended_action or (
                "Evacuate low-lying areas if instructed. Avoid flood-prone zones. "
                "Follow official evacuation guidance immediately."
            )

        elif alert_level == AlertLevel.EMERGENCY:
            title = "EMERGENCY: Extreme Flood Risk"
            message = (
                f"EXTREME FLOOD EMERGENCY declared for monitored area {area_id}. "
                f"Current risk score: {risk_score:.1f}. Immediate threat to life and property."
            )
            recommendation = prediction.recommended_action or (
                "EVACUATE IMMEDIATELY. Move to higher ground. "
                "Do not attempt to cross floodwaters. Contact emergency services."
            )
        else:
            title = "Flood Alert"
            message = f"Flood alert issued for area {area_id}. Risk score: {risk_score:.1f}."
            recommendation = prediction.recommended_action or "Follow official guidance."

        return title, message, recommendation
