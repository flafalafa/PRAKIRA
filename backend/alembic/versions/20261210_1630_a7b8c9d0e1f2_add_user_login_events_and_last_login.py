"""Add last_login columns to users and user_login_events table.

Revision ID: a7b8c9d0e1f2
Revises: f6a7b8c9d0e1
Create Date: 2026-12-10 16:30:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "a7b8c9d0e1f2"
down_revision: Union[str, None] = "f6a7b8c9d0e1"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column("users", sa.Column("last_login_at", sa.DateTime(timezone=True), nullable=True))
    op.add_column("users", sa.Column("last_login_method", sa.String(length=32), nullable=True))
    op.add_column("users", sa.Column("last_login_platform", sa.String(length=32), nullable=True))
    op.add_column("users", sa.Column("last_login_device", sa.String(length=255), nullable=True))

    op.create_table(
        "user_login_events",
        sa.Column("id", sa.String(length=36), primary_key=True),
        sa.Column(
            "user_id",
            sa.String(length=36),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("auth_method", sa.String(length=32), nullable=False, server_default="local"),
        sa.Column("platform", sa.String(length=32), nullable=True),
        sa.Column("device_name", sa.String(length=255), nullable=True),
        sa.Column("os_version", sa.String(length=128), nullable=True),
        sa.Column("app_version", sa.String(length=64), nullable=True),
        sa.Column("user_agent", sa.String(length=512), nullable=True),
        sa.Column("ip_address", sa.String(length=64), nullable=True),
        sa.Column(
            "logged_in_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
    )
    op.create_index(
        "ix_user_login_events_user_time",
        "user_login_events",
        ["user_id", "logged_in_at"],
    )
    op.create_index(
        "ix_user_login_events_time",
        "user_login_events",
        ["logged_in_at"],
    )


def downgrade() -> None:
    op.drop_index("ix_user_login_events_time", table_name="user_login_events")
    op.drop_index("ix_user_login_events_user_time", table_name="user_login_events")
    op.drop_table("user_login_events")
    op.drop_column("users", "last_login_device")
    op.drop_column("users", "last_login_platform")
    op.drop_column("users", "last_login_method")
    op.drop_column("users", "last_login_at")
