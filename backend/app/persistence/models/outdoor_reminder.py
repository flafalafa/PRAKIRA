"""SQLAlchemy ORM model for scheduled Outdoor Rain Window reminders (O-03)."""
import uuid
from sqlalchemy import (
    CheckConstraint,
    Column,
    DateTime,
    Enum as SAEnum,
    Float,
    ForeignKey,
    Index,
    Integer,
    String,
)
from sqlalchemy.sql import func

from app.persistence.base import Base


class OutdoorReminderModel(Base):
    """Scheduled outdoor rain check reminder with 0.01 deg coordinate minimization."""

    __tablename__ = "outdoor_reminders"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    lat_rounded = Column(Float, nullable=False)
    lng_rounded = Column(Float, nullable=False)
    activity_type = Column(String(32), nullable=False, default="commute", server_default="commute")
    target_time = Column(DateTime(timezone=True), nullable=False)
    notify_before_minutes = Column(Integer, nullable=False, default=30, server_default="30")
    notify_at = Column(DateTime(timezone=True), nullable=False)
    status = Column(
        SAEnum("pending", "sent", "cancelled", "expired", name="outdoor_reminder_status"),
        nullable=False,
        default="pending",
        server_default="pending",
    )
    last_rain_risk = Column(String(16), nullable=True)
    sent_at = Column(DateTime(timezone=True), nullable=True)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    __table_args__ = (
        CheckConstraint(
            "notify_before_minutes BETWEEN 5 AND 180",
            name="ck_outdoor_reminders_notify_before",
        ),
        Index("ix_outdoor_reminders_status_notify", "status", "notify_at"),
        Index("ix_outdoor_reminders_user", "user_id", "target_time"),
    )
