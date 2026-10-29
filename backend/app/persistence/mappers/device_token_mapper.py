"""Device Token Mapper."""
from app.domain.entities.device_token import DeviceToken, DevicePlatform
from app.persistence.models.device_token import DeviceTokenModel
import pytz

class DeviceTokenMapper:
    @staticmethod
    def to_domain(model: DeviceTokenModel) -> DeviceToken:
        return DeviceToken(
            id=model.id,
            user_id=model.user_id,
            token=model.token,
            platform=model.platform,
            device_identifier=model.device_identifier,
            is_active=model.is_active,
            created_at=model.created_at.replace(tzinfo=pytz.UTC) if model.created_at.tzinfo is None else model.created_at,
            updated_at=model.updated_at.replace(tzinfo=pytz.UTC) if model.updated_at.tzinfo is None else model.updated_at,
            last_seen_at=model.last_seen_at.replace(tzinfo=pytz.UTC) if model.last_seen_at.tzinfo is None else model.last_seen_at,
        )

    @staticmethod
    def to_model(domain: DeviceToken) -> DeviceTokenModel:
        return DeviceTokenModel(
            id=domain.id,
            user_id=domain.user_id,
            token=domain.token,
            platform=domain.platform,
            device_identifier=domain.device_identifier,
            is_active=domain.is_active,
            created_at=domain.created_at,
            updated_at=domain.updated_at,
            last_seen_at=domain.last_seen_at,
        )
