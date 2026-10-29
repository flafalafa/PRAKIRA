"""Bootstrap Admin User Script."""
import asyncio
import os
import sys

# Ensure backend root is in PYTHONPATH
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))

from app.persistence.lifecycle import session_lifecycle
from app.persistence.repositories.user_repository import SQLAlchemyUserRepository
from app.domain.user import User
from app.api.security.roles import Role
from passlib.context import CryptContext

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

async def bootstrap():
    admin_username = os.getenv("ADMIN_USERNAME", "admin")
    admin_password = os.getenv("ADMIN_PASSWORD")
    
    if not admin_password:
        print("ERROR: ADMIN_PASSWORD environment variable must be set.")
        sys.exit(1)
        
    print(f"Bootstrapping admin user: {admin_username}")
    
    async with session_lifecycle() as session:
        repo = SQLAlchemyUserRepository(session)
        existing_admin = await repo.get_by_username(admin_username)
        
        if existing_admin:
            print("Admin user already exists. Updating password.")
            existing_admin.password_hash = pwd_context.hash(admin_password)
            await repo.save(existing_admin)
            await session.commit()
            print("Admin user updated successfully.")
            return
            
        print("Creating new admin user.")
        new_admin = User(
            id=None, # Will be set by model default
            username=admin_username,
            password_hash=pwd_context.hash(admin_password),
            role=Role.ADMIN,
            is_active=True
        )
        
        await repo.save(new_admin)
        await session.commit()
        print("Admin user created successfully.")
        return

if __name__ == "__main__":
    asyncio.run(bootstrap())
