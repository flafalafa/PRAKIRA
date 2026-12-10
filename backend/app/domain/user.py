"""User Domain Entity."""
from dataclasses import dataclass, field
from typing import Optional
from datetime import datetime
from app.api.security.roles import Role

@dataclass
class User:
    """Core domain representation of a system user."""
    id: str
    username: str
    password_hash: str
    role: Role = Role.USER
    is_active: bool = True
    email: Optional[str] = None
    full_name: Optional[str] = None
    is_verified: bool = False
    verification_code: Optional[str] = None
    verification_code_expires: Optional[datetime] = None
    verification_attempts: int = 0
    auth_provider: str = "local"
    reset_token: Optional[str] = None
    reset_token_expires: Optional[datetime] = None
    last_login_at: Optional[datetime] = None
    last_login_method: Optional[str] = None
    last_login_platform: Optional[str] = None
    last_login_device: Optional[str] = None
    created_at: Optional[datetime] = None
    updated_at: Optional[datetime] = None
