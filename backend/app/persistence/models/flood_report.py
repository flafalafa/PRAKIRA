"""SQLAlchemy ORM Models for Citizen Flood Reports (R-01)."""
import uuid
from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Column,
    DateTime,
    Enum as SAEnum,
    Float,
    ForeignKey,
    Index,
    Integer,
    JSON,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
)
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.ext.compiler import compiles
from sqlalchemy.sql import func
from sqlalchemy.types import UserDefinedType

from app.persistence.base import Base


class GeographyPoint(UserDefinedType):
    """PostGIS geography(Point, 4326) with WKT text fallback on SQLite."""

    cache_ok = True

    def get_col_spec(self, **kw) -> str:
        return "geography(Point,4326)"

    def dialect_impl(self, dialect):
        if dialect.name == "sqlite":
            return dialect.type_descriptor(Text())
        return self


@compiles(GeographyPoint, "sqlite")
def _compile_geography_point_sqlite(element, compiler, **kw) -> str:
    return "TEXT"


class FloodReportModel(Base):
    """Citizen water-level report table."""

    __tablename__ = "flood_reports"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    client_report_id = Column(String(36), nullable=False)
    location = Column(GeographyPoint(), nullable=False)
    location_public = Column(GeographyPoint(), nullable=False)
    gps_accuracy_m = Column(Float, nullable=True)
    location_source = Column(
        SAEnum("gps", "manual", name="report_location_source"),
        nullable=False,
        default="gps",
        server_default="gps",
    )
    area_id = Column(
        String(64),
        ForeignKey("areas.id"),
        nullable=True,
    )
    nearest_river_id = Column(String(100), nullable=True)
    level_code = Column(SmallInteger, nullable=False)
    level_cm_mid = Column(SmallInteger, nullable=False)
    trend = Column(
        SAEnum("rising", "steady", "falling", name="report_trend"),
        nullable=False,
    )
    spot_type = Column(
        SAEnum("street", "yard", "inside_house", "river_gauge", name="report_spot"),
        nullable=False,
    )
    observed_at = Column(DateTime(timezone=True), nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )
    status = Column(
        SAEnum("pending", "corroborated", "rejected", "expired", name="report_status"),
        nullable=False,
        default="pending",
        server_default="pending",
    )
    trust_score = Column(
        Float,
        nullable=False,
        default=0.5,
        server_default="0.5",
    )
    hidden = Column(Boolean, nullable=False, default=False, server_default="false")
    flag_count = Column(Integer, nullable=False, default=0, server_default="0")
    prediction_snapshot = Column(
        JSON().with_variant(JSONB(), "postgresql"),
        nullable=True,
    )
    photo_id = Column(String(36), nullable=True)

    __table_args__ = (
        CheckConstraint("level_code BETWEEN 0 AND 5", name="ck_flood_reports_level_code"),
        CheckConstraint("trust_score BETWEEN 0 AND 1", name="ck_flood_reports_trust_score"),
        UniqueConstraint("user_id", "client_report_id", name="uq_flood_reports_user_client_id"),
        Index("ix_flood_reports_area_time", "area_id", "observed_at"),
        Index("ix_flood_reports_status_time", "status", "observed_at"),
    )


class ReportPhotoModel(Base):
    """Metadata for optional citizen report photo (EXIF stripped)."""

    __tablename__ = "report_photos"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    report_id = Column(
        String(36),
        ForeignKey("flood_reports.id", ondelete="CASCADE"),
        nullable=False,
    )
    storage_path = Column(Text, nullable=False)
    width = Column(Integer, nullable=False)
    height = Column(Integer, nullable=False)
    size_bytes = Column(Integer, nullable=False)
    sha256 = Column(String(64), nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    __table_args__ = (Index("ix_report_photos_sha", "sha256"),)


class ReportConfirmationModel(Base):
    """Neighbor corroboration or receded confirmation."""

    __tablename__ = "report_confirmations"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    report_id = Column(
        String(36),
        ForeignKey("flood_reports.id", ondelete="CASCADE"),
        nullable=False,
    )
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    kind = Column(
        SAEnum("still_there", "receded", name="confirmation_kind"),
        nullable=False,
    )
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    __table_args__ = (
        UniqueConstraint("report_id", "user_id", name="uq_report_confirmations_report_user"),
    )


class ReportFlagModel(Base):
    """User moderation flags on a citizen flood report."""

    __tablename__ = "report_flags"

    id = Column(String(36), primary_key=True, default=lambda: str(uuid.uuid4()))
    report_id = Column(
        String(36),
        ForeignKey("flood_reports.id", ondelete="CASCADE"),
        nullable=False,
    )
    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    reason = Column(String(32), nullable=False)
    created_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        nullable=False,
    )

    __table_args__ = (
        CheckConstraint(
            "reason IN ('wrong_info','abuse','privacy','other')",
            name="ck_report_flags_reason",
        ),
        UniqueConstraint("report_id", "user_id", name="uq_report_flags_report_user"),
    )


class ReporterTrustModel(Base):
    """Per-user reporter trust score and private quality badges."""

    __tablename__ = "reporter_trust"

    user_id = Column(
        String(36),
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True,
    )
    score = Column(Float, nullable=False, default=0.5, server_default="0.5")
    total_reports = Column(Integer, nullable=False, default=0, server_default="0")
    corroborated_count = Column(Integer, nullable=False, default=0, server_default="0")
    rejected_count = Column(Integer, nullable=False, default=0, server_default="0")
    badges = Column(
        JSON().with_variant(ARRAY(Text()), "postgresql"),
        nullable=False,
        default=list,
    )
    updated_at = Column(
        DateTime(timezone=True),
        server_default=func.now(),
        onupdate=func.now(),
        nullable=False,
    )

    __table_args__ = (
        CheckConstraint("score BETWEEN 0 AND 1", name="ck_reporter_trust_score"),
    )
