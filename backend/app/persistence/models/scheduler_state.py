from datetime import datetime, timezone
from sqlalchemy import String, DateTime
from sqlalchemy.orm import Mapped, mapped_column
from app.persistence.base import Base

class SchedulerStateModel(Base):
    """
    Tracks the leadership lease and execution schedule for distributed background tasks.
    Supports Continuous Heartbeat Election to prevent split-brain schedulers.
    """
    __tablename__ = "scheduler_state"
    
    id: Mapped[str] = mapped_column(String(50), primary_key=True)
    leader_worker_id: Mapped[str] = mapped_column(String(100), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    last_run_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=True)
    
    # Standard audit fields
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc), nullable=False)
