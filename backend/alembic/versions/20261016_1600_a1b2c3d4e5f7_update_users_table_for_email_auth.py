"""update_users_table_for_email_auth

Revision ID: a1b2c3d4e5f7
Revises: 2851f6b8a98a
Create Date: 2026-10-16 16:00:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa

# revision identifiers, used by Alembic.
revision: str = 'a1b2c3d4e5f7'
down_revision: str | None = '2851f6b8a98a'
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # Add new columns to users table
    op.add_column('users', sa.Column('email', sa.String(255), nullable=True))
    op.add_column('users', sa.Column('full_name', sa.String(255), nullable=True))
    op.add_column('users', sa.Column('is_verified', sa.Boolean(), server_default='false', nullable=False))
    op.add_column('users', sa.Column('verification_code', sa.String(6), nullable=True))
    op.add_column('users', sa.Column('verification_code_expires', sa.DateTime(timezone=True), nullable=True))
    op.add_column('users', sa.Column('verification_attempts', sa.Integer(), server_default='0', nullable=False))
    op.add_column('users', sa.Column('auth_provider', sa.String(20), server_default='local', nullable=False))
    op.add_column('users', sa.Column('reset_token', sa.String(255), nullable=True))
    op.add_column('users', sa.Column('reset_token_expires', sa.DateTime(timezone=True), nullable=True))

    # Migrate existing usernames that are emails into the email column
    op.execute("UPDATE users SET email = username, is_verified = true, auth_provider = 'local' WHERE username LIKE '%@%'")

    # Create unique index on email
    op.create_index('idx_users_email', 'users', ['email'], unique=True)
    op.create_index('idx_users_reset_token', 'users', ['reset_token'])


def downgrade() -> None:
    op.drop_index('idx_users_reset_token', table_name='users')
    op.drop_index('idx_users_email', table_name='users')
    op.drop_column('users', 'reset_token_expires')
    op.drop_column('users', 'reset_token')
    op.drop_column('users', 'auth_provider')
    op.drop_column('users', 'verification_attempts')
    op.drop_column('users', 'verification_code_expires')
    op.drop_column('users', 'verification_code')
    op.drop_column('users', 'is_verified')
    op.drop_column('users', 'full_name')
    op.drop_column('users', 'email')
