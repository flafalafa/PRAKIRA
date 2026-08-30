"""Area Provider Mapping Domain Entity."""
import uuid
from typing import Optional
from pydantic import BaseModel, ConfigDict, Field, model_validator
from datetime import datetime, timezone

from app.domain.value_objects.core import TimestampUTC
from app.domain.exceptions.area_exceptions import AreaValidationError

class AreaProviderMapping(BaseModel):
    """
    Area Provider Mapping Domain Entity.
    Represents an immutable mapping between an Area and an external provider identifier.
    """
    model_config = ConfigDict(frozen=True)

    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    area_id: str
    provider: str
    external_code: str
    created_at: TimestampUTC = Field(default_factory=lambda: TimestampUTC(value=datetime.now(timezone.utc)))
    updated_at: TimestampUTC = Field(default_factory=lambda: TimestampUTC(value=datetime.now(timezone.utc)))

    @model_validator(mode='after')
    def validate_rules(self):
        if not self.area_id or not self.area_id.strip():
            raise AreaValidationError("area_id cannot be empty.")
        if not self.provider or not self.provider.strip():
            raise AreaValidationError("provider cannot be empty.")
        if not self.external_code or not self.external_code.strip():
            raise AreaValidationError("external_code cannot be empty.")
        return self

    @classmethod
    def create(cls, area_id: str, provider: str, external_code: str) -> "AreaProviderMapping":
        """Factory method to create a new AreaProviderMapping."""
        # Clean up whitespace proactively
        provider_clean = provider.strip().upper()
        external_code_clean = external_code.strip()
        
        return cls(
            area_id=area_id,
            provider=provider_clean,
            external_code=external_code_clean
        )
