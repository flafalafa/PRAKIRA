"""Alert SQLAlchemy Persistence Model."""
from sqlalchemy import Column, String, Float, DateTime, Enum as SAEnum, Index
from sqlalchemy.dialects.postgresql import JSONB
from app.entities.base import BaseEntity
from app.entities.timestamps import TimestampMixin
from app.domain.entities.alert import AlertLevel, AlertStatus


class AlertModel(BaseEntity, TimestampMixin):
    """SQLAlchemy ORM model for the alerts table."""
    __tablename__ = "alerts"

    id = Column(String(36), primary_key=True)
    area_id = Column(String(36), nullable=False, index=True)
    prediction_id = Column(String(36), nullable=False)

    alert_level = Column(SAEnum(AlertLevel, name="alertlevel"), nullable=False)
    status = Column(SAEnum(AlertStatus, name="alertstatus"), nullable=False, default=AlertStatus.ACTIVE, index=True)

    title = Column(String(255), nullable=False)
    message = Column(String, nullable=False)
    recommendation = Column(String, nullable=True)

    risk_score = Column(Float, nullable=False)
    confidence = Column(Float, nullable=True)

    # Structured explanation stored as JSONB for future extensibility
    explanation = Column(JSONB, nullable=False, default=dict)

    issued_at = Column(DateTime(timezone=True), nullable=False)
    # updated_at and created_at come from TimestampMixin
    expires_at = Column(DateTime(timezone=True), nullable=True)
    resolved_at = Column(DateTime(timezone=True), nullable=True)

    __table_args__ = (
        Index("ix_alerts_area_status", "area_id", "status"),
    )
