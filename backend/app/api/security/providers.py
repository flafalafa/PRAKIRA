"""Authentication Providers."""
from typing import Optional
from fastapi import Request
import jwt
from app.api.security.authentication import BaseAuthenticationProvider
from app.api.security.context import SecurityContext
from app.api.security.roles import Role
from app.api.security.exceptions import InvalidToken, ExpiredToken, InvalidAPIKey
from app.config.settings import settings
from app.core.logger import get_logger

logger = get_logger(__name__)

class JWTAuthenticationProvider(BaseAuthenticationProvider):
    name = "JWT"
    
    def __init__(self):
        # We don't hardcode secrets here anymore, we use settings dynamically
        pass
        
    async def authenticate(self, request: Request) -> Optional[SecurityContext]:
        auth_header = request.headers.get("Authorization")
        if not auth_header or not auth_header.startswith("Bearer "):
            return None
            
        token = auth_header.split(" ")[1]
        secret = settings.jwt.secret_key.get_secret_value() if settings.jwt.secret_key else "unsafe-dev-secret"
        
        try:
            payload = jwt.decode(token, secret, algorithms=[settings.jwt.algorithm])
            
            # Validate token type
            if payload.get("token_type") != "access":
                logger.warning("Authentication failed: not an access token")
                raise InvalidToken()
                
            user_id: str = payload.get("sub")
            if not user_id:
                logger.warning("Authentication failed: missing sub claim")
                raise InvalidToken()
                
            role_str = payload.get("role")
            roles = [Role(role_str)] if role_str else []
            
            return SecurityContext(
                principal_id=user_id,
                principal_type="USER",
                authentication_method=self.name,
                roles=roles
            )
            
        except jwt.ExpiredSignatureError:
            logger.warning("Authentication failed: expired token")
            raise ExpiredToken()
        except jwt.PyJWTError as e:
            logger.warning(f"Authentication failed: invalid token {str(e)}")
            raise InvalidToken()

class APIKeyAuthenticationProvider(BaseAuthenticationProvider):
    name = "API_KEY"
    
    def __init__(self, valid_keys: list[str] = None):
        self.valid_keys = valid_keys or ["valid_api_key"]
        
    async def authenticate(self, request: Request) -> Optional[SecurityContext]:
        api_key = request.headers.get("X-API-Key")
        if not api_key:
            return None
            
        if api_key not in self.valid_keys:
            logger.warning("Authentication failed: invalid API key")
            raise InvalidAPIKey()
            
        return SecurityContext(
            principal_id="service_account",
            principal_type="SERVICE",
            authentication_method=self.name,
            roles=[Role.SERVICE]
        )
