"""Pydantic schemas for Admin Dashboard Users & Login Activity APIs."""
from datetime import datetime
from typing import List, Optional
from pydantic import BaseModel, ConfigDict


class AdminUsersSummarySchema(BaseModel):
    total_users: int
    google_users: int
    local_users: int
    active_users: int
    verified_users: int


class AdminUserItemSchema(BaseModel):
    id: str
    email: Optional[str] = None
    username: str
    full_name: Optional[str] = None
    auth_provider: str
    role: str
    is_active: bool
    is_verified: bool
    created_at: Optional[datetime] = None
    last_login_at: Optional[datetime] = None
    last_login_method: Optional[str] = None
    last_login_platform: Optional[str] = None
    last_login_device: Optional[str] = None
    active_devices_count: int = 0


class AdminUsersListResponse(BaseModel):
    summary: AdminUsersSummarySchema
    items: List[AdminUserItemSchema]
    total: int
    limit: int
    offset: int
    generated_at: datetime


class AdminUserStatusUpdateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    is_active: bool


class AdminLoginEventItemSchema(BaseModel):
    id: str
    user_id: str
    email: Optional[str] = None
    full_name: Optional[str] = None
    auth_method: str
    platform: Optional[str] = None
    device_name: Optional[str] = None
    os_version: Optional[str] = None
    app_version: Optional[str] = None
    user_agent: Optional[str] = None
    ip_address: Optional[str] = None
    logged_in_at: datetime


class AdminDeviceItemSchema(BaseModel):
    id: str
    user_id: str
    email: Optional[str] = None
    full_name: Optional[str] = None
    platform: str
    device_identifier: Optional[str] = None
    is_active: bool
    last_seen_at: datetime
    created_at: Optional[datetime] = None


class AdminLoginActivityResponse(BaseModel):
    events: List[AdminLoginEventItemSchema]
    devices: List[AdminDeviceItemSchema]
    total_events: int
    total_active_devices: int
    generated_at: datetime
