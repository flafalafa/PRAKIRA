"""Add engine_tier and effective_tier columns to flood_predictions (R-13).

Revision ID: d4e5f6a7b8c9
Revises: c3d4e5f6a7b8
Create Date: 2026-12-09 17:00:00.000000
"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

revision: str = "d4e5f6a7b8c9"
down_revision: Union[str, None] = "c3d4e5f6a7b8"
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.add_column(
        "flood_predictions",
        sa.Column("engine_tier", sa.String(length=16), nullable=True),
    )
    op.add_column(
        "flood_predictions",
        sa.Column("effective_tier", sa.String(length=16), nullable=True),
    )
    op.execute(
        """
        UPDATE flood_predictions
        SET
            engine_tier = CASE
                WHEN risk_level::text IN ('HIGH', 'VERY_HIGH', 'EXTREME') THEN 'BAHAYA'
                WHEN risk_level::text = 'MEDIUM' THEN 'WASPADA'
                ELSE 'RENDAH'
            END,
            effective_tier = CASE
                WHEN risk_level::text IN ('HIGH', 'VERY_HIGH', 'EXTREME') THEN 'BAHAYA'
                WHEN risk_level::text = 'MEDIUM' THEN 'WASPADA'
                ELSE 'RENDAH'
            END
        WHERE engine_tier IS NULL
        """
    )


def downgrade() -> None:
    op.drop_column("flood_predictions", "effective_tier")
    op.drop_column("flood_predictions", "engine_tier")
