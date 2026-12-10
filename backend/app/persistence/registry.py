"""Central ORM registry for future model registration."""

# Central import point for all ORM models.
# This ensures that Base.metadata.create_all() (or Alembic) 
# sees all models before generating migrations.

# Future imports will look like:
# from app.models.weather import WeatherData
# from app.models.prediction import FloodPrediction

from app.core.logger import get_logger

logger = get_logger(__name__)

def register_models() -> None:
    """
    Called by the bootstrap process or Alembic env.py to ensure 
    all declarative models are loaded into the SQLAlchemy registry.
    """
    logger.info("ORM registry initialized. Models loaded into metadata.")
    from app.persistence.models.prediction import FloodPredictionModel
    from app.persistence.models.area import AreaModel
    from app.persistence.models.area_mapping import AreaProviderMappingModel
    from app.persistence.models.scheduler_state import SchedulerStateModel
    from app.persistence.models.user import UserModel
    from app.persistence.models.alert import AlertModel
    from app.persistence.models.device_token import DeviceTokenModel
    from app.persistence.models.feature_flag import FeatureFlagModel, FeatureFlagAuditModel
    from app.persistence.models.flood_report import (
        FloodReportModel,
        ReportPhotoModel,
        ReportConfirmationModel,
        ReportFlagModel,
        ReporterTrustModel,
    )
    from app.persistence.models.outdoor_reminder import OutdoorReminderModel
    from app.persistence.models.rain_forecast_eval import RainForecastEvalModel
    from app.persistence.models.user_login_event import UserLoginEventModel

