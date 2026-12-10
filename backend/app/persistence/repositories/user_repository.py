"""User Repository Implementation."""
from typing import Optional
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.persistence.models.user import UserModel
from app.domain.user import User

class SQLAlchemyUserRepository:
    """SQLAlchemy implementation of user repository."""

    def __init__(self, session: AsyncSession):
        self.session = session

    def _to_entity(self, model: UserModel) -> Optional[User]:
        if not model:
            return None
        return User(
            id=model.id,
            username=model.username,
            password_hash=model.password_hash,
            role=model.role,
            is_active=model.is_active,
            email=model.email,
            full_name=model.full_name,
            is_verified=model.is_verified,
            verification_code=model.verification_code,
            verification_code_expires=model.verification_code_expires,
            verification_attempts=model.verification_attempts,
            auth_provider=model.auth_provider,
            reset_token=model.reset_token,
            reset_token_expires=model.reset_token_expires,
            last_login_at=model.last_login_at,
            last_login_method=model.last_login_method,
            last_login_platform=model.last_login_platform,
            last_login_device=model.last_login_device,
            created_at=model.created_at,
            updated_at=model.updated_at,
        )

    def _to_model(self, entity: User) -> UserModel:
        if not entity:
            return None
        return UserModel(
            id=entity.id,
            username=entity.username,
            password_hash=entity.password_hash,
            role=entity.role,
            is_active=entity.is_active,
            email=entity.email,
            full_name=entity.full_name,
            is_verified=entity.is_verified,
            verification_code=entity.verification_code,
            verification_code_expires=entity.verification_code_expires,
            verification_attempts=entity.verification_attempts,
            auth_provider=entity.auth_provider,
            reset_token=entity.reset_token,
            reset_token_expires=entity.reset_token_expires,
            last_login_at=entity.last_login_at,
            last_login_method=entity.last_login_method,
            last_login_platform=entity.last_login_platform,
            last_login_device=entity.last_login_device,
            created_at=entity.created_at,
            updated_at=entity.updated_at,
        )

    async def get_by_username(self, username: str) -> Optional[User]:
        """Fetch a user by username."""
        stmt = select(UserModel).where(UserModel.username == username)
        result = await self.session.execute(stmt)
        model = result.scalar_one_or_none()
        return self._to_entity(model) if model else None

    async def get_by_email(self, email: str) -> Optional[User]:
        """Fetch a user by email."""
        stmt = select(UserModel).where(UserModel.email == email)
        result = await self.session.execute(stmt)
        model = result.scalar_one_or_none()
        return self._to_entity(model) if model else None

    async def get_by_id(self, id: str) -> Optional[User]:
        """Fetch a user by id."""
        stmt = select(UserModel).where(UserModel.id == id)
        result = await self.session.execute(stmt)
        model = result.scalar_one_or_none()
        return self._to_entity(model) if model else None

    async def get_by_reset_token(self, token: str) -> Optional[User]:
        """Fetch a user by password reset token."""
        stmt = select(UserModel).where(UserModel.reset_token == token)
        result = await self.session.execute(stmt)
        model = result.scalar_one_or_none()
        return self._to_entity(model) if model else None

    async def save(self, user: User) -> User:
        """Save a user entity to the database (create or update)."""
        model = self._to_model(user)
        merged_model = await self.session.merge(model)
        await self.session.flush()
        await self.session.refresh(merged_model)
        return self._to_entity(merged_model)

    async def create(self, user: User) -> User:
        """Alias for save() — create a new user."""
        return await self.save(user)
