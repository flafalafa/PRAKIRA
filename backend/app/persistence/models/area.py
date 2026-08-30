"""Area Database Model."""
from datetime import datetime, timezone
from sqlalchemy import String, Float, DateTime, Text
from sqlalchemy.orm import Mapped, mapped_column

from app.persistence.base import Base

class AreaModel(Base):
    """SQLAlchemy Model for the Area entity."""
    __tablename__ = "areas"

    id: Mapped[str] = mapped_column(String, primary_key=True, index=True)
    code: Mapped[str] = mapped_column(String, unique=True, index=True, nullable=False)
    name: Mapped[str] = mapped_column(String, nullable=False)
    
    province: Mapped[str] = mapped_column(String, nullable=False)
    city: Mapped[str] = mapped_column(String, nullable=False)
    district: Mapped[str] = mapped_column(String, nullable=False)
    village: Mapped[str] = mapped_column(String, nullable=False)
    postal_code: Mapped[str] = mapped_column(String, nullable=False)
    
    latitude: Mapped[float] = mapped_column(Float, nullable=False)
    longitude: Mapped[float] = mapped_column(Float, nullable=False)
    
    boundary_polygon: Mapped[str] = mapped_column(Text, nullable=True)
    
    elevation: Mapped[float] = mapped_column(Float, nullable=False)
    area_size: Mapped[float] = mapped_column(Float, nullable=False)
    
    timezone: Mapped[str] = mapped_column(String, default="Asia/Jakarta", nullable=False)
    
    status: Mapped[str] = mapped_column(String, index=True, nullable=False)
    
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
