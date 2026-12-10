"""create_flood_reports_tables

Revision ID: c3d4e5f6a7b8
Revises: b2c3d4e5f6a7
Create Date: 2026-12-09 16:30:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql

from app.persistence.models.flood_report import GeographyPoint

# revision identifiers, used by Alembic.
revision: str = "c3d4e5f6a7b8"
down_revision: str | None = "b2c3d4e5f6a7"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    bind = op.get_bind()
    is_pg = bind.dialect.name == "postgresql"

    if is_pg:
        op.execute("CREATE EXTENSION IF NOT EXISTS postgis")
        op.execute("CREATE EXTENSION IF NOT EXISTS pgcrypto")

    op.create_table(
        "flood_reports",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("client_report_id", sa.String(length=36), nullable=False),
        sa.Column("location", GeographyPoint(), nullable=False),
        sa.Column("location_public", GeographyPoint(), nullable=False),
        sa.Column("gps_accuracy_m", sa.Float(), nullable=True),
        sa.Column(
            "location_source",
            sa.Enum("gps", "manual", name="report_location_source"),
            server_default="gps",
            nullable=False,
        ),
        sa.Column("area_id", sa.String(length=64), nullable=True),
        sa.Column("nearest_river_id", sa.String(length=100), nullable=True),
        sa.Column("level_code", sa.SmallInteger(), nullable=False),
        sa.Column("level_cm_mid", sa.SmallInteger(), nullable=False),
        sa.Column(
            "trend",
            sa.Enum("rising", "steady", "falling", name="report_trend"),
            nullable=False,
        ),
        sa.Column(
            "spot_type",
            sa.Enum("street", "yard", "inside_house", "river_gauge", name="report_spot"),
            nullable=False,
        ),
        sa.Column("observed_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.Column(
            "status",
            sa.Enum("pending", "corroborated", "rejected", "expired", name="report_status"),
            server_default="pending",
            nullable=False,
        ),
        sa.Column("trust_score", sa.Float(), server_default="0.5", nullable=False),
        sa.Column("hidden", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("flag_count", sa.Integer(), server_default="0", nullable=False),
        sa.Column(
            "prediction_snapshot",
            sa.JSON().with_variant(postgresql.JSONB(astext_type=sa.Text()), "postgresql"),
            nullable=True,
        ),
        sa.Column("photo_id", sa.String(length=36), nullable=True),
        sa.CheckConstraint("level_code BETWEEN 0 AND 5", name="ck_flood_reports_level_code"),
        sa.CheckConstraint("trust_score BETWEEN 0 AND 1", name="ck_flood_reports_trust_score"),
        sa.ForeignKeyConstraint(["area_id"], ["areas.id"]),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "client_report_id", name="uq_flood_reports_user_client_id"),
    )
    op.create_index("ix_flood_reports_area_time", "flood_reports", ["area_id", "observed_at"])
    op.create_index("ix_flood_reports_status_time", "flood_reports", ["status", "observed_at"])
    if is_pg:
        op.execute("CREATE INDEX ix_flood_reports_location ON flood_reports USING gist (location)")
        op.execute("CREATE INDEX ix_flood_reports_public ON flood_reports USING gist (location_public)")

    op.create_table(
        "report_photos",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("report_id", sa.String(length=36), nullable=False),
        sa.Column("storage_path", sa.Text(), nullable=False),
        sa.Column("width", sa.Integer(), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["report_id"], ["flood_reports.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_report_photos_sha", "report_photos", ["sha256"])

    op.create_table(
        "report_confirmations",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("report_id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column(
            "kind",
            sa.Enum("still_there", "receded", name="confirmation_kind"),
            nullable=False,
        ),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.ForeignKeyConstraint(["report_id"], ["flood_reports.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("report_id", "user_id", name="uq_report_confirmations_report_user"),
    )

    op.create_table(
        "report_flags",
        sa.Column("id", sa.String(length=36), nullable=False),
        sa.Column("report_id", sa.String(length=36), nullable=False),
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("reason", sa.String(length=32), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint(
            "reason IN ('wrong_info','abuse','privacy','other')",
            name="ck_report_flags_reason",
        ),
        sa.ForeignKeyConstraint(["report_id"], ["flood_reports.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("report_id", "user_id", name="uq_report_flags_report_user"),
    )

    op.create_table(
        "reporter_trust",
        sa.Column("user_id", sa.String(length=36), nullable=False),
        sa.Column("score", sa.Float(), server_default="0.5", nullable=False),
        sa.Column("total_reports", sa.Integer(), server_default="0", nullable=False),
        sa.Column("corroborated_count", sa.Integer(), server_default="0", nullable=False),
        sa.Column("rejected_count", sa.Integer(), server_default="0", nullable=False),
        sa.Column(
            "badges",
            sa.JSON().with_variant(postgresql.ARRAY(sa.Text()), "postgresql"),
            server_default=sa.text("'{}'::text[]") if is_pg else sa.text("'[]'"),
            nullable=False,
        ),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False),
        sa.CheckConstraint("score BETWEEN 0 AND 1", name="ck_reporter_trust_score"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("user_id"),
    )


def downgrade() -> None:
    bind = op.get_bind()
    is_pg = bind.dialect.name == "postgresql"

    op.drop_table("reporter_trust")
    op.drop_table("report_flags")
    op.drop_table("report_confirmations")
    op.drop_index("ix_report_photos_sha", table_name="report_photos")
    op.drop_table("report_photos")
    if is_pg:
        op.execute("DROP INDEX IF EXISTS ix_flood_reports_public")
        op.execute("DROP INDEX IF EXISTS ix_flood_reports_location")
    op.drop_index("ix_flood_reports_status_time", table_name="flood_reports")
    op.drop_index("ix_flood_reports_area_time", table_name="flood_reports")
    op.drop_table("flood_reports")
    if is_pg:
        for enum_name in (
            "confirmation_kind",
            "report_status",
            "report_spot",
            "report_trend",
            "report_location_source",
        ):
            op.execute(f"DROP TYPE IF EXISTS {enum_name}")
