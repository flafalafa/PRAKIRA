"""Bootstrap Dedicated Admin User Script."""
import asyncio
import os
import sys

# Ensure backend root is in PYTHONPATH
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))

from passlib.context import CryptContext
from app.api.security.roles import Role
from app.domain.user import User
from app.persistence.lifecycle import session_lifecycle
from app.persistence.registry import register_models
from app.persistence.repositories.user_repository import SQLAlchemyUserRepository

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


async def bootstrap() -> None:
    register_models()
    admin_email = os.getenv("ADMIN_EMAIL", os.getenv("ADMIN_USERNAME", "admin@prakira.my.id")).strip()
    admin_password = os.getenv("ADMIN_PASSWORD", "").strip()
    admin_full_name = os.getenv("ADMIN_FULL_NAME", "PRAKIRA Admin").strip()

    if len(admin_password) < 8:
        print("ERROR: ADMIN_PASSWORD environment variable must be set (min 8 chars).")
        sys.exit(1)

    print(f"Bootstrapping dedicated admin account: {admin_email}")

    async with session_lifecycle() as session:
        repo = SQLAlchemyUserRepository(session)
        existing = await repo.get_by_email(admin_email) or await repo.get_by_username(admin_email)

        if existing:
            existing.email = admin_email
            existing.username = admin_email
            existing.full_name = existing.full_name or admin_full_name
            existing.password_hash = pwd_context.hash(admin_password)
            existing.role = Role.ADMIN
            existing.is_active = True
            existing.is_verified = True
            await repo.save(existing)
            await session.commit()
            print(f"Dedicated admin updated: {admin_email}")
            return

        new_admin = User(
            id=None,
            username=admin_email,
            email=admin_email,
            full_name=admin_full_name,
            password_hash=pwd_context.hash(admin_password),
            role=Role.ADMIN,
            is_active=True,
            is_verified=True,
            auth_provider="local",
        )
        await repo.save(new_admin)
        await session.commit()
        print(f"Dedicated admin created: {admin_email}")


if __name__ == "__main__":
    asyncio.run(bootstrap())
