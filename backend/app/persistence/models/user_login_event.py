"""SQLAlchemy ORM model for user login & device activity audit."""
import uuid
from sqlalchemy import Column, DateTime, ForeignKey, Index, String
from sqlalchemy.sql import func

from app.persistence.base import Base


class UserLoginEventModel(Base):
    """Stores each successful user sign-in along with client device metadata."""

    __tablename__ = "user_login_events"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    auth_method = Column(String(32), nullable=False, default="local")
    platform = Column(String(32), nullable=True)
    device_name = Column(String(255), nullable=True)
    os_version = Column(String(128), nullable=True)
    app_version = Column(String(64), nullable=True)
    user_agent = Column(String(512), nullable=True)
    ip_address = Column(String(64), nullable=True)
    logged_in_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    __table_args__ = (
        Index("ix_user_login_events_user_time", "user_id", "logged_in_at"),
        Index("ix_user_login_events_time", "logged_in_at"),
    )
