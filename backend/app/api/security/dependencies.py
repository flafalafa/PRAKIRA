"""FastAPI Security Dependencies."""
from fastapi import Request, Depends, HTTPException, status
from typing import Callable
from app.api.security.context import SecurityContext
from app.api.security.roles import Role
from app.api.security.permissions import Permission
from app.api.security.registry import AuthenticationRegistry
from app.api.security.providers import JWTAuthenticationProvider, APIKeyAuthenticationProvider
from app.api.security.exceptions import SecurityException, AuthenticationRequired
from app.api.security.policies import SecurityPolicy
from app.core.exceptions import AppException
from app.api.v1.schemas.error_codes import ErrorCode

# Register default providers
AuthenticationRegistry.register(JWTAuthenticationProvider())
AuthenticationRegistry.register(APIKeyAuthenticationProvider())

async def get_current_user(request: Request) -> SecurityContext:
    try:
        context = await AuthenticationRegistry.authenticate(request)
        if not context:
            raise AuthenticationRequired()
        return context
    except SecurityException as e:
        raise AppException(
            error_code=ErrorCode.AUTHENTICATION_REQUIRED,
            message="Valid authentication credentials required.",
            status_code=401
        )

def require_role(role: Role) -> Callable:
    async def role_checker(context: SecurityContext = Depends(get_current_user)):
        try:
            SecurityPolicy.require_role(context, role)
            return context
        except SecurityException as e:
            raise AppException(
                error_code=ErrorCode.FORBIDDEN,
                message="You do not have permission to perform this action.",
                status_code=403
            )
    return role_checker

def require_permission(permission: Permission) -> Callable:
    async def permission_checker(context: SecurityContext = Depends(get_current_user)):
        try:
            SecurityPolicy.require_permission(context, permission)
            return context
        except SecurityException as e:
            raise AppException(
                error_code=ErrorCode.FORBIDDEN,
                message="You do not have permission to perform this action.",
                status_code=403
            )
    return permission_checker
