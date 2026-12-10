"""Pydantic Schemas for Feature Flags."""
from datetime import datetime
from typing import Any, Dict, List, Optional
from pydantic import BaseModel, ConfigDict, Field, field_validator


class FlagUpdateRequest(BaseModel):
    """Request body for PUT /admin/flags/{key}."""

    model_config = ConfigDict(extra="forbid")

    enabled: bool
    scope_area_id: Optional[str] = Field(default=None, max_length=64)
    config: Optional[Dict[str, Any]] = None

    @field_validator("config")
    @classmethod
    def validate_config(cls, v: Optional[Dict[str, Any]]) -> Optional[Dict[str, Any]]:
        if v is None:
            return v
        if "allowlist_user_ids" in v:
            allowlist = v["allowlist_user_ids"]
            if not isinstance(allowlist, list) or not all(
                isinstance(item, str) for item in allowlist
            ):
                raise ValueError("allowlist_user_ids must be a list of strings")
        return v


class FlagsResponse(BaseModel):
    """Response for GET /config/flags."""

    flags: Dict[str, bool]
    generated_at: datetime


class FlagUpdateResponse(BaseModel):
    """Response for PUT /admin/flags/{key}."""

    key: str
    scope_area_id: Optional[str] = None
    enabled: bool
    config: Dict[str, Any]
    updated_at: datetime
