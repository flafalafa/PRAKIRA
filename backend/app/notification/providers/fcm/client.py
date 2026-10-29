"""FCM Client Implementation."""
import firebase_admin
from firebase_admin import credentials, messaging
from typing import Dict, Any, List, Optional
from app.core.logger import get_logger
from app.config.settings import settings

logger = get_logger(__name__)

class FCMClient:
    _initialized = False

    def __init__(self):
        self._initialize_firebase()

    def _initialize_firebase(self):
        if FCMClient._initialized:
            return

        if not settings.firebase.enabled:
            logger.info("Firebase is disabled in settings. FCMClient will operate in NO-OP mode.")
            return

        try:
            # Check if default app is already initialized
            firebase_admin.get_app()
            FCMClient._initialized = True
        except ValueError:
            if settings.firebase.credentials_path:
                try:
                    cred = credentials.Certificate(settings.firebase.credentials_path)
                    firebase_admin.initialize_app(cred)
                    FCMClient._initialized = True
                    logger.info("Firebase Admin SDK initialized successfully.")
                except Exception as e:
                    logger.error(f"Failed to initialize Firebase Admin SDK with credentials: {e}")
            else:
                try:
                    # Fallback to default credentials (e.g., environment variables or metadata server)
                    firebase_admin.initialize_app()
                    FCMClient._initialized = True
                    logger.info("Firebase Admin SDK initialized with default credentials.")
                except Exception as e:
                    logger.error(f"Failed to initialize Firebase Admin SDK defaults: {e}")

    async def send(self, payload: Dict[str, Any]) -> str:
        if not settings.firebase.enabled or not FCMClient._initialized:
            logger.debug(f"FCMClient (NO-OP) mock sent message: {payload}")
            return "mock-message-id"

        token = payload.get("token")
        if not token:
            raise ValueError("Token is required in payload")

        message = messaging.Message(
            notification=messaging.Notification(
                title=payload.get("notification", {}).get("title"),
                body=payload.get("notification", {}).get("body"),
            ),
            data=payload.get("data", {}),
            token=token,
        )

        try:
            response = messaging.send(message)
            logger.info(f"FCM message sent successfully: {response}")
            return response
        except messaging.UnregisteredError as e:
            logger.warning(f"FCM token unregistered: {e}")
            raise
        except Exception as e:
            logger.error(f"FCM send failed: {e}")
            raise
