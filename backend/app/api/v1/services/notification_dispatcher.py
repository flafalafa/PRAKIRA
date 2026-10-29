"""Notification Dispatcher."""
from typing import List, Optional
from firebase_admin import messaging
from app.domain.entities.alert import Alert
from app.persistence.repositories.device_token_repository import SQLDeviceTokenRepository
from app.notification.providers.fcm.client import FCMClient
from app.core.logger import get_logger

logger = get_logger(__name__)

class NotificationDispatcher:
    def __init__(self, device_repo: SQLDeviceTokenRepository, fcm_client: FCMClient):
        self._device_repo = device_repo
        self._fcm_client = fcm_client

    async def dispatch_alert(self, alert: Alert) -> None:
        """
        Dispatches an Alert via Push Notification to all active device tokens.
        If a token is permanently invalid, it will be deactivated.
        """
        logger.info(f"Dispatching notifications for Alert {alert.id}")
        
        # Get all active tokens for global broadcast MVP
        tokens = await self._device_repo.get_all_active_tokens()
        if not tokens:
            logger.info("No active device tokens found for dispatch.")
            return

        payload = {
            "notification": {
                "title": f"{alert.alert_level.name} Flood Alert",
                "body": alert.title
            },
            "data": {
                "alert_id": alert.id,
                "area_id": alert.area_id,
                "alert_level": alert.alert_level.name
            }
        }

        for token in tokens:
            payload["token"] = token.token
            try:
                await self._fcm_client.send(payload)
            except messaging.UnregisteredError:
                logger.warning(f"Token {token.token} is unregistered. Deactivating.")
                await self._device_repo.deactivate_token(token.token)
            except Exception as e:
                # Other temporary failures, do not deactivate
                logger.error(f"Temporary delivery failure for token {token.token}: {e}")
