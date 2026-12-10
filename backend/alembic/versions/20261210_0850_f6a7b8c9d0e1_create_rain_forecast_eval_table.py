"""Create rain_forecast_eval table for anonymous accuracy tracking (O-08).

Revision ID: f6a7b8c9d0e1
Revises: e5f6a7b8c9d0
Create Date: 2026-12-10 08:50:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "f6a7b8c9d0e1"
down_revision: Union[str, None] = "e5f6a7b8c9d0"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        "rain_forecast_eval",
        sa.Column("id", sa.BigInteger(), primary_key=True, autoincrement=True),
        sa.Column("point_id", sa.String(length=64), nullable=False),
        sa.Column("issued_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("lead_min", sa.SmallInteger(), nullable=False),
        sa.Column("predicted_class", sa.SmallInteger(), nullable=False),
        sa.Column("observed_class", sa.SmallInteger(), nullable=True),
        sa.Column("observed_at", sa.DateTime(timezone=True), nullable=True),
        sa.UniqueConstraint(
            "point_id",
            "issued_at",
            "lead_min",
            name="uq_rain_eval_point_issued_lead",
        ),
    )
    op.create_index("ix_rain_eval_issued", "rain_forecast_eval", ["issued_at"])


def downgrade() -> None:
    op.drop_index("ix_rain_eval_issued", table_name="rain_forecast_eval")
    op.drop_table("rain_forecast_eval")
