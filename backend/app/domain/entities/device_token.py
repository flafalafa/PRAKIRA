"""Device Token Domain Entity."""
import uuid
from enum import Enum
from typing import Optional
from dataclasses import dataclass
from datetime import datetime, timezone

class DevicePlatform(str, Enum):
    ANDROID = "ANDROID"
    IOS = "IOS"
    WEB = "WEB"

@dataclass
class DeviceToken:
    id: str
    user_id: str
    token: str
    platform: DevicePlatform
    device_identifier: Optional[str]
    is_active: bool
    created_at: datetime
    updated_at: datetime
    last_seen_at: datetime

    @classmethod
    def create(
        cls,
        user_id: str,
        token: str,
        platform: DevicePlatform,
        device_identifier: Optional[str] = None
    ) -> "DeviceToken":
        now = datetime.now(timezone.utc)
        return cls(
            id=str(uuid.uuid4()),
            user_id=user_id,
            token=token,
            platform=platform,
            device_identifier=device_identifier,
            is_active=True,
            created_at=now,
            updated_at=now,
            last_seen_at=now,
        )

    def deactivate(self) -> "DeviceToken":
        now = datetime.now(timezone.utc)
        return DeviceToken(
            id=self.id,
            user_id=self.user_id,
            token=self.token,
            platform=self.platform,
            device_identifier=self.device_identifier,
            is_active=False,
            created_at=self.created_at,
            updated_at=now,
            last_seen_at=now,
        )

    def mark_seen(self) -> "DeviceToken":
        now = datetime.now(timezone.utc)
        return DeviceToken(
            id=self.id,
            user_id=self.user_id,
            token=self.token,
            platform=self.platform,
            device_identifier=self.device_identifier,
            is_active=True,
            created_at=self.created_at,
            updated_at=now,
            last_seen_at=now,
        )
