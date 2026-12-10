"""SQLAlchemy ORM model for anonymous Outdoor Rain Window accuracy evaluation (O-08)."""
from sqlalchemy import (
    BigInteger,
    Column,
    DateTime,
    Index,
    Integer,
    SmallInteger,
    String,
    UniqueConstraint,
)

from app.persistence.base import Base


class RainForecastEvalModel(Base):
    """Stores predicted vs observed rain classes at 25 fixed Jabodetabek points (zero user data)."""

    __tablename__ = "rain_forecast_eval"

    id = Column(
        BigInteger().with_variant(Integer(), "sqlite"),
        primary_key=True,
        autoincrement=True,
    )
    point_id = Column(String(64), nullable=False)
    issued_at = Column(DateTime(timezone=True), nullable=False)
    lead_min = Column(SmallInteger, nullable=False)
    predicted_class = Column(SmallInteger, nullable=False)
    observed_class = Column(SmallInteger, nullable=True)
    observed_at = Column(DateTime(timezone=True), nullable=True)

    __table_args__ = (
        UniqueConstraint(
            "point_id",
            "issued_at",
            "lead_min",
            name="uq_rain_eval_point_issued_lead",
        ),
        Index("ix_rain_eval_issued", "issued_at"),
    )
