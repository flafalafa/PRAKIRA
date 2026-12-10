"""Feature Flag and Feature Flag Audit ORM Models."""
from sqlalchemy import (
    BigInteger,
    Boolean,
    Column,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    JSON,
    String,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.sql import func

from app.persistence.base import Base


class FeatureFlagModel(Base):
    """SQLAlchemy model for global and per-area feature flags."""

    __tablename__ = "feature_flags"

    id = Column(
        BigInteger().with_variant(Integer, "sqlite"),
        primary_key=True,
        autoincrement=True,
    )
    key = Column(String(100), nullable=False)
    scope_area_id = Column(
        String(64),
        ForeignKey("areas.id", ondelete="CASCADE"),
        nullable=True,
    )
    enabled = Column(Boolean, nullable=False, default=False, server_default="false")
    config = Column(
        JSON().with_variant(JSONB(), "postgresql"),
        nullable=False,
        default=dict,
    )
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )
    updated_by = Column(String(36), nullable=True)

    __table_args__ = (
        Index(
            "ux_feature_flags_key_scope",
            "key",
            text("COALESCE(scope_area_id, '00000000-0000-0000-0000-000000000000')"),
            unique=True,
        ),
    )


class FeatureFlagAuditModel(Base):
    """Audit trail for feature flag changes."""

    __tablename__ = "feature_flag_audit"

    id = Column(
        BigInteger().with_variant(Integer, "sqlite"),
        primary_key=True,
        autoincrement=True,
    )
    key = Column(String(100), nullable=False)
    scope_area_id = Column(String(64), nullable=True)
    old_enabled = Column(Boolean, nullable=True)
    new_enabled = Column(Boolean, nullable=True)
    changed_by = Column(String(36), nullable=True)
    changed_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
