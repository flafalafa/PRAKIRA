"""Create outdoor_reminders table with 0.01 deg rounded coords (O-03).

Revision ID: e5f6a7b8c9d0
Revises: d4e5f6a7b8c9
Create Date: 2026-12-09 17:30:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "e5f6a7b8c9d0"
down_revision: Union[str, None] = "d4e5f6a7b8c9"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "outdoor_reminders",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column(
            "user_id",
            sa.String(length=36),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("lat_rounded", sa.Float(), nullable=False),
        sa.Column("lng_rounded", sa.Float(), nullable=False),
        sa.Column(
            "activity_type",
            sa.String(length=32),
            nullable=False,
            server_default="commute",
        ),
        sa.Column("target_time", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "notify_before_minutes",
            sa.Integer(),
            nullable=False,
            server_default="30",
        ),
        sa.Column("notify_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "status",
            sa.Enum(
                "pending",
                "sent",
                "cancelled",
                "expired",
                name="outdoor_reminder_status",
            ),
            nullable=False,
            server_default="pending",
        ),
        sa.Column("last_rain_risk", sa.String(length=16), nullable=True),
        sa.Column("sent_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            "notify_before_minutes BETWEEN 5 AND 180",
            name="ck_outdoor_reminders_notify_before",
        ),
    )
    op.create_index(
        "ix_outdoor_reminders_status_notify",
        "outdoor_reminders",
        ["status", "notify_at"],
    )
    op.create_index(
        "ix_outdoor_reminders_user",
        "outdoor_reminders",
        ["user_id", "target_time"],
    )


def downgrade() -> None:
    op.drop_index("ix_outdoor_reminders_user", table_name="outdoor_reminders")
    op.drop_index("ix_outdoor_reminders_status_notify", table_name="outdoor_reminders")
    op.drop_table("outdoor_reminders")
    sa.Enum(name="outdoor_reminder_status").drop(op.get_bind(), checkfirst=True)
