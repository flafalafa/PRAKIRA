"""Area Provider Mapping Database Model."""
from datetime import datetime, timezone
from sqlalchemy import String, DateTime, ForeignKey, UniqueConstraint
from sqlalchemy.orm import Mapped, mapped_column

from app.persistence.base import Base

class AreaProviderMappingModel(Base):
    """SQLAlchemy Model for AreaProviderMapping entity."""
    __tablename__ = "area_provider_mappings"

    id: Mapped[str] = mapped_column(String, primary_key=True, index=True)
    area_id: Mapped[str] = mapped_column(String, ForeignKey("areas.id", ondelete="CASCADE"), index=True, nullable=False)
    provider: Mapped[str] = mapped_column(String, index=True, nullable=False)
    external_code: Mapped[str] = mapped_column(String, nullable=False)
    
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), 
        default=lambda: datetime.now(timezone.utc),
        nullable=False
    )
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), 
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False
    )

    __table_args__ = (
        UniqueConstraint('area_id', 'provider', name='uq_area_provider'),
    )
