import uuid
from typing import List
from datetime import datetime, timezone
from sqlalchemy.ext.asyncio import AsyncSession

from app.domain.services.alert_rule_service import AlertRuleService
from app.persistence.repositories.alert_repository import SQLAlertRepository

from app.collectors.providers.bmkg.collector import BMKGCollector
from app.pipeline.pipeline import EnterprisePipeline
from app.pipeline.canonical import CanonicalRecord
from app.decision.orchestrator.context import OrchestratorContext
from app.decision.orchestrator.workflow import DecisionWorkflow
from app.decision.orchestrator.state import WorkflowState
from app.prediction.generator import PredictionGenerator
from app.domain.entities.flood_prediction import FloodPrediction, RiskClassificationPolicy
from app.domain.value_objects.core import TimestampUTC, Duration
from app.domain.value_objects.hydrology import WaterLevel
from app.domain.value_objects.analysis import PredictionConfidence, RiskScore
from app.persistence.repositories.prediction_repository import SQLPredictionRepository
from app.core.logger import get_logger
from app.prediction.exceptions import PredictionGenerationFailure, PredictionGenerationConflict

logger = get_logger(__name__)

import hashlib
from sqlalchemy import text

def _generate_lock_key(area_id: str) -> int:
    # Generate a stable 64-bit signed integer using MD5 for pg_try_advisory_xact_lock
    hash_bytes = hashlib.md5(area_id.encode('utf-8')).digest()
    return int.from_bytes(hash_bytes[:8], byteorder='big', signed=True)

from app.domain.interfaces.area_repository import IAreaRepository
from app.domain.interfaces.area_mapping_repository import IAreaMappingRepository
from app.domain.exceptions.area_exceptions import AreaProviderMappingNotFound, AreaNotFound, AreaArchived

class PredictionGenerationService:
    def __init__(
        self, 
        session: AsyncSession, 
        area_repository: IAreaRepository,
        mapping_repository: IAreaMappingRepository
    ):
        self.session = session
        self.repository = SQLPredictionRepository(session)
        self.area_repository = area_repository
        self.mapping_repository = mapping_repository
        self.policy = RiskClassificationPolicy()
        
    async def generate_prediction_for_area(self, area_id: str) -> FloodPrediction:
        logger.info(f"Generating manual prediction for area: {area_id}")
        
        # Step 1: Area Existence Validation
        area = await self.area_repository.find_by_id(area_id)
        if not area:
            raise AreaNotFound(f"Area {area_id} not found")
            
        # Step 2: Archived Area Protection
        if area.is_archived():
            raise AreaArchived("Cannot generate prediction for archived area.")
        
        # Step 3: Advisory Lock
        lock_key = _generate_lock_key(area_id)
        lock_acquired = await self.session.execute(
            text("SELECT pg_try_advisory_xact_lock(:key)"),
            {"key": lock_key}
        )
        if not lock_acquired.scalar():
            raise PredictionGenerationConflict("Prediction generation is already in progress for this area.")
            
        # Resolve Mapping (Non-blocking fallback to prevent scheduler failure on unmapped areas)
        mapping = await self.mapping_repository.find_by_area_and_provider(area_id, "BMKG")
        if mapping:
            adm4_code = mapping.external_code
        else:
            logger.warning(f"No specific BMKG mapping found for area {area_id}. Using default Jabodetabek regional code.")
            adm4_code = "31.71.06.1001"

        
        # Step 2: Fetch Real BMKG Data
        collector = BMKGCollector()
        try:
            await collector.connect()
            raw_payload = await collector.fetch(adm4_code=adm4_code)
        except Exception as e:
            logger.error(f"Failed to fetch BMKG data: {e}")
            raise PredictionGenerationFailure(f"BMKG fetch failed: {e}") from e
        finally:
            await collector.disconnect()
            
        # Step 3: Normalize / Run Enterprise Pipeline
        try:
            parsed_data = await collector.parse(raw_payload)
            normalized_data = await collector.normalize(parsed_data)
            await collector.validate(normalized_data)
            
            canonical_records: List[CanonicalRecord] = EnterprisePipeline.process(
                raw_dto=normalized_data,
                provider_id="BMKG"
            )
        except Exception as e:
            logger.error(f"Enterprise Pipeline failed: {e}")
            raise PredictionGenerationFailure(f"Pipeline failed: {e}") from e
            
        if not canonical_records:
            raise PredictionGenerationFailure("Pipeline produced no CanonicalRecords.")
            
        # Step 4: Build Orchestrator Context
        weather_observations = []
        rainfall_observations = []
        
        for record in canonical_records:
            # BMKG transformer now emits canonical names ('rainfall', not 'tp').
            w_meas = [m for m in record.measurements if m.parameter != 'rainfall']
            r_meas = [m for m in record.measurements if m.parameter == 'rainfall']
            
            if w_meas:
                weather_record = record.model_copy(update={'measurements': w_meas})
                weather_observations.append(weather_record)
            if r_meas:
                rainfall_record = record.model_copy(update={'measurements': r_meas})
                rainfall_observations.append(rainfall_record)
                
        workflow_id = str(uuid.uuid4())
        context = OrchestratorContext(
            workflow_id=workflow_id,
            weather_observations=weather_observations,
            rainfall_observations=rainfall_observations,
            river_observations=[],
            radar_observations=[],
            area_metadata={"area_id": area_id},
            historical_metadata={}
        )
        
        # Step 5: Execute Decision Workflow
        orchestrator_result = await DecisionWorkflow.execute(context)
        
        if orchestrator_result.state == WorkflowState.FAILED:
            errors = ", ".join(orchestrator_result.errors)
            raise PredictionGenerationFailure(f"DecisionWorkflow FAILED: {errors}")
            
        # Step 6: Generate Prediction Result
        try:
            prediction_result = PredictionGenerator.generate(orchestrator_result)
        except Exception as e:
            logger.error(f"PredictionGenerator failed: {e}")
            raise PredictionGenerationFailure(f"PredictionGenerator failed: {e}") from e
            
        # Step 7: Resolve Forecast Time Window
        timestamps = [r.timestamp for r in canonical_records]
        min_ts = TimestampUTC(value=min(timestamps))
        max_ts = TimestampUTC(value=max(timestamps))
        
        # Step 8: Map to FloodPrediction Domain Entity
        pred_time = TimestampUTC(value=prediction_result.prediction_time)
        
        flood_depth = WaterLevel(value=prediction_result.estimated_flood_depth) if prediction_result.estimated_flood_depth is not None else None
        duration = Duration(value=prediction_result.estimated_duration) if prediction_result.estimated_duration is not None else None
        eat = TimestampUTC(value=datetime.fromtimestamp(prediction_result.estimated_arrival_time, tz=timezone.utc)) if prediction_result.estimated_arrival_time is not None else None
        
        domain_prediction = FloodPrediction.generate(
            prediction_code=prediction_result.prediction_code,
            area_id=area_id,
            prediction_time=pred_time,
            forecast_start=min_ts,
            forecast_end=max_ts,
            prediction_source="BMKG",
            prediction_method="DecisionWorkflow",
            risk_score=RiskScore(value=prediction_result.risk_score),
            confidence_score=PredictionConfidence(value=prediction_result.confidence),
            recommended_action=prediction_result.recommendation,
            policy=self.policy,
            flood_probability=None,
            estimated_flood_depth=flood_depth,
            expected_duration=duration,
            river_id=None,
            estimated_arrival_time=eat,
            rainfall_reference=None,
            river_reference=None,
            weather_reference=None
        )
        
        # Explanation mapping based on how FloodPrediction handles it
        # Actually `explanation` isn't in FloodPrediction constructor, it's usually not mapped directly, 
        # or it is stored in `supporting_factors` or similar if needed. Wait, in the audit we saw:
        # `explanation` is not natively inside FloodPrediction but keep fallback just in case...
        # So I don't need to explicitly assign it unless required.
        
        # Step 9: Persist to PostgreSQL
        try:
            saved_prediction = await self.repository.save(domain_prediction)
            await self.session.commit()
            logger.info(f"Successfully generated and persisted prediction: {saved_prediction.id}")
        except Exception as e:
            await self.session.rollback()
            logger.error(f"Persistence failed: {e}")
            raise PredictionGenerationFailure(f"Persistence failed: {e}") from e

        # Step 10: Alert Rule Evaluation (after prediction is safely committed)
        # This step is isolated — any failure does not roll back the prediction.
        try:
            await self._evaluate_and_persist_alert(saved_prediction)
        except Exception as e:
            logger.error(
                f"Alert evaluation failed for prediction {saved_prediction.id}: {e}. "
                f"Prediction was persisted successfully. Alert generation will retry next cycle."
            )
        
        return saved_prediction

    async def _evaluate_and_persist_alert(self, prediction) -> None:
        """
        Evaluate alert rules for a persisted prediction and manage the alert lifecycle.

        Cases:
        - VERY_LOW / LOW: resolve any existing ACTIVE alerts.
        - MEDIUM: create WARNING alert if no equivalent active alert exists.
        - HIGH / VERY_HIGH: create DANGER alert if no equivalent active alert exists.
        - EXTREME: create EMERGENCY alert if no equivalent active alert exists.
        """
        from app.domain.entities.flood_prediction import RiskLevel
        from app.persistence.repositories.device_token_repository import SQLDeviceTokenRepository
        from app.notification.providers.fcm.client import FCMClient
        from app.api.v1.services.notification_dispatcher import NotificationDispatcher

        alert_repository = SQLAlertRepository(self.session)
        alert_candidate = AlertRuleService.evaluate(prediction)

        if alert_candidate is None:
            # Risk is LOW or VERY_LOW — resolve any existing active alerts
            resolved_count = await alert_repository.resolve_active_alerts_for_area(prediction.area_id)
            if resolved_count:
                await self.session.commit()
                logger.info(
                    f"Risk recovered for area {prediction.area_id}. "
                    f"Resolved {resolved_count} active alert(s)."
                )
            return

        # Check for existing equivalent active alert (duplicate prevention)
        existing = await alert_repository.get_active_equivalent(
            prediction.area_id, alert_candidate.alert_level
        )
        if existing:
            logger.info(
                f"Duplicate alert suppressed: an ACTIVE {alert_candidate.alert_level.value} "
                f"alert already exists for area {prediction.area_id} (alert_id={existing.id})."
            )
            return

        # Persist the new alert
        await alert_repository.save(alert_candidate)
        await self.session.commit()
        logger.info(
            f"Alert persisted: {alert_candidate.alert_level.value} for area "
            f"{prediction.area_id} (alert_id={alert_candidate.id})"
        )

        # Trigger Push Notification
        try:
            device_repo = SQLDeviceTokenRepository(self.session)
            fcm_client = FCMClient()
            dispatcher = NotificationDispatcher(device_repo, fcm_client)
            await dispatcher.dispatch_alert(alert_candidate)
        except Exception as e:
            logger.error(f"FCM Dispatch failed for alert {alert_candidate.id}: {e}")
