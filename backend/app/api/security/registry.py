"""Authentication Provider Registry."""
from typing import List, Optional
from app.api.security.authentication import BaseAuthenticationProvider
from app.api.security.context import SecurityContext

class AuthenticationRegistry:
    _providers: List[BaseAuthenticationProvider] = []
    
    @classmethod
    def register(cls, provider: BaseAuthenticationProvider) -> None:
        cls._providers.append(provider)
        
    @classmethod
    def get_providers(cls) -> List[BaseAuthenticationProvider]:
        return cls._providers
        
    @classmethod
    async def authenticate(cls, request) -> Optional[SecurityContext]:
        for provider in cls._providers:
            context = await provider.authenticate(request)
            if context:
                return context
        return None
