"""Device Token SQLAlchemy Model."""
from sqlalchemy import Column, String, Boolean, DateTime, ForeignKey, Enum as SQLEnum, Index
from app.entities.base import BaseEntity
from app.entities.timestamps import TimestampMixin
from app.domain.entities.device_token import DevicePlatform

class DeviceTokenModel(BaseEntity, TimestampMixin):
    __tablename__ = "device_tokens"

    user_id = Column(String(36), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    token = Column(String(512), nullable=False, unique=True, index=True)
    platform = Column(SQLEnum(DevicePlatform), nullable=False)
    device_identifier = Column(String(255), nullable=True)
    is_active = Column(Boolean, default=True, nullable=False, index=True)
    last_seen_at = Column(DateTime(timezone=True), nullable=False)
    
    __table_args__ = (
        Index('ix_device_tokens_user_active', 'user_id', 'is_active'),
    )
