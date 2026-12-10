"""Scheduler tasks for background processing."""
import asyncio
import uuid
from datetime import datetime, timezone, timedelta
from sqlalchemy import select, func

from app.core.logger import get_logger
from app.config.settings import settings
from app.persistence.lifecycle import session_lifecycle
from app.persistence.models.scheduler_state import SchedulerStateModel
from app.api.v1.dependencies.area import get_area_repository
from app.api.v1.services.prediction_generation_service import PredictionGenerationService
from app.persistence.models.prediction import FloodPredictionModel

logger = get_logger(__name__)

POLL_INTERVAL = 15
LEASE_DURATION = 60
SCHEDULER_ID = "prediction_scheduler"
REPORT_STATUS_JOB_INTERVAL_SECONDS = 120
OUTDOOR_REMINDER_JOB_INTERVAL_SECONDS = 60
OUTDOOR_INGEST_JOB_INTERVAL_SECONDS = 300
OUTDOOR_EVAL_JOB_INTERVAL_SECONDS = 600
DAILY_CALIBRATION_JOB_INTERVAL_SECONDS = 86400


async def run_report_status_job() -> dict | None:
    """Run citizen report corroboration & expiration if feature flag is enabled."""
    from app.api.v1.services.feature_flag_service import FeatureFlagService
    from app.api.v1.services.report_trust_service import ReportTrustService

    async with session_lifecycle() as session:
        flag_service = FeatureFlagService(session)
        if not await flag_service.is_enabled("citizen_reports_enabled"):
            return None
        trust_service = ReportTrustService(session)
        return await trust_service.run_status_cycle()


async def run_daily_calibration_job() -> dict | None:
    """Run read-only daily calibration metrics and 90-day photo retention if enabled."""
    from app.api.v1.services.feature_flag_service import FeatureFlagService
    from app.api.v1.services.report_calibration_service import ReportCalibrationService
    from app.api.v1.services.report_trust_service import ReportTrustService

    async with session_lifecycle() as session:
        flag_service = FeatureFlagService(session)
        if not await flag_service.is_enabled("citizen_reports_enabled"):
            return None
        calibration_service = ReportCalibrationService(session)
        metrics = await calibration_service.run_daily_calibration()
        deleted_photos = await ReportTrustService(session).cleanup_expired_photos()
        metrics["deleted_expired_photos"] = deleted_photos
        return metrics


async def run_outdoor_ingest_job() -> dict | None:
    """Ingest zoom-7 Jabodetabek radar tiles and refresh BMKG CAP cache every 5 min."""
    from app.api.v1.services.feature_flag_service import FeatureFlagService
    from app.collectors.providers.outdoor.bmkg_nowcast_client import BMKGNowcastClient
    from app.collectors.providers.outdoor.frame_store import RadarFrameStore

    async with session_lifecycle() as session:
        if not await FeatureFlagService(session).is_enabled("outdoor_enabled"):
            return None

    radar_stats = await RadarFrameStore.ingest_latest()
    try:
        alerts = await BMKGNowcastClient().fetch_active_alerts(jabodetabek_only=True)
        radar_stats["bmkg_active_alerts"] = len(alerts)
    except Exception as exc:
        logger.warning(f"BMKG CAP background refresh failed: {exc}")
    return radar_stats


async def run_outdoor_reminder_job() -> dict | None:
    """Dispatch due outdoor reminders (non-emergency push) if feature flag is enabled."""
    from app.api.v1.services.feature_flag_service import FeatureFlagService
    from app.api.v1.services.outdoor_service import OutdoorService

    async with session_lifecycle() as session:
        flag_service = FeatureFlagService(session)
        if not (
            await flag_service.is_enabled("outdoor_enabled")
            and await flag_service.is_enabled("outdoor_reminders")
        ):
            return None
        return await OutdoorService(session).dispatch_due_reminders()


async def run_rain_eval_job() -> dict | None:
    """Evaluate 25 Jabodetabek reference points for Rain Window accuracy every 10 min."""
    from app.api.v1.services.feature_flag_service import FeatureFlagService
    from app.api.v1.services.rain_eval_service import RainEvalService

    async with session_lifecycle() as session:
        if not await FeatureFlagService(session).is_enabled("outdoor_enabled"):
            return None
        return await RainEvalService(session).run_eval_cycle()

class SchedulerLeaderElection:
    def __init__(self, worker_id: str):
        self.worker_id = worker_id

    async def try_acquire_leadership(self) -> bool:
        """
        Attempts to acquire or renew leadership using a short row-level lock.
        Returns True if leadership was successfully acquired/renewed, False otherwise.
        """
        try:
            async with session_lifecycle() as session:
                # Use PostgreSQL database time for strict clock authority
                db_now = (await session.execute(select(func.now()))).scalar()
                now = db_now.replace(tzinfo=timezone.utc) if db_now.tzinfo is None else db_now
                
                stmt = select(SchedulerStateModel).where(SchedulerStateModel.id == SCHEDULER_ID).with_for_update()
                state = (await session.execute(stmt)).scalar_one_or_none()
                new_expires_at = now + timedelta(seconds=LEASE_DURATION)
                
                if not state:
                    # Initialize first lease
                    logger.info(f"Worker {self.worker_id} creating initial scheduler lease.")
                    state = SchedulerStateModel(
                        id=SCHEDULER_ID,
                        leader_worker_id=self.worker_id,
                        expires_at=new_expires_at,
                        last_run_at=now - timedelta(days=365) # Force immediate run
                    )
                    session.add(state)
                    await session.commit()
                    return True
                
                # Check ownership or expiration
                if state.leader_worker_id == self.worker_id:
                    # Renew lease
                    state.expires_at = new_expires_at
                    await session.commit()
                    return True
                    
                if state.expires_at < now:
                    # Lease expired, take over
                    logger.info(f"Worker {self.worker_id} taking over leadership from {state.leader_worker_id} (lease expired).")
                    state.leader_worker_id = self.worker_id
                    state.expires_at = new_expires_at
                    await session.commit()
                    return True
                
                # Another worker is the valid leader
                await session.rollback()
                return False
                
        except Exception as e:
            logger.error(f"Database error during leadership election: {e}")
            return False

    async def get_last_run(self) -> datetime:
        try:
            async with session_lifecycle() as session:
                state = await session.get(SchedulerStateModel, SCHEDULER_ID)
                return state.last_run_at if state and state.last_run_at else await self.get_db_time()
        except Exception as e:
            logger.error(f"Database error getting last_run_at: {e}")
            return datetime.now(timezone.utc) # Default to now so we don't accidentally run on failure

    async def get_db_time(self) -> datetime:
        try:
            async with session_lifecycle() as session:
                db_now = (await session.execute(select(func.now()))).scalar()
                return db_now.replace(tzinfo=timezone.utc) if db_now.tzinfo is None else db_now
        except Exception as e:
            logger.error(f"Database error getting db time: {e}")
            return datetime.now(timezone.utc)

    async def was_area_processed_recently(self, area_id: str, threshold: datetime) -> bool:
        try:
            async with session_lifecycle() as session:
                stmt = select(FloodPredictionModel.id).where(
                    FloodPredictionModel.area_id == area_id,
                    FloodPredictionModel.created_at >= threshold
                ).limit(1)
                result = (await session.execute(stmt)).scalar_one_or_none()
                return result is not None
        except Exception as e:
            logger.error(f"Error checking recent predictions: {e}")
            return False # Default to false to ensure processing

    async def update_last_run(self) -> None:
        try:
            async with session_lifecycle() as session:
                stmt = select(SchedulerStateModel).where(SchedulerStateModel.id == SCHEDULER_ID).with_for_update()
                state = (await session.execute(stmt)).scalar_one_or_none()
                if state and state.leader_worker_id == self.worker_id:
                    db_now = (await session.execute(select(func.now()))).scalar()
                    state.last_run_at = db_now.replace(tzinfo=timezone.utc) if db_now.tzinfo is None else db_now
                    await session.commit()
        except Exception as e:
            logger.error(f"Database error updating last_run_at: {e}")

async def run_prediction_scheduler() -> None:
    """
    Continuous Heartbeat Election scheduler background task.
    Supports multi-worker Kubernetes scaling with automatic takeover.
    """
    worker_id = str(uuid.uuid4())
    interval = settings.scheduler.interval_seconds
    
    logger.info(f"Worker {worker_id} started prediction scheduler polling. Interval: {interval}s")
    election = SchedulerLeaderElection(worker_id)
    last_report_job_run = datetime.min.replace(tzinfo=timezone.utc)
    last_outdoor_ingest_run = datetime.min.replace(tzinfo=timezone.utc)
    last_outdoor_eval_run = datetime.min.replace(tzinfo=timezone.utc)
    last_outdoor_job_run = datetime.min.replace(tzinfo=timezone.utc)
    last_calibration_job_run = datetime.min.replace(tzinfo=timezone.utc)
    
    try:
        while True:
            try:
                # 1. Attempt leadership
                is_leader = await election.try_acquire_leadership()
                
                if not is_leader:
                    # Follower polling
                    await asyncio.sleep(POLL_INTERVAL)
                    continue
                
                # We are the LEADER
                last_run = await election.get_last_run()
                now = await election.get_db_time()

                # Run citizen report corroboration & expiration job every 2 minutes
                if (now - last_report_job_run).total_seconds() >= REPORT_STATUS_JOB_INTERVAL_SECONDS:
                    try:
                        await run_report_status_job()
                        last_report_job_run = now
                    except asyncio.CancelledError:
                        raise
                    except Exception as e:
                        logger.error(f"Report status job failed: {str(e)}", exc_info=True)

                # Run outdoor radar + BMKG CAP ingest every 5 minutes
                if (now - last_outdoor_ingest_run).total_seconds() >= OUTDOOR_INGEST_JOB_INTERVAL_SECONDS:
                    try:
                        await run_outdoor_ingest_job()
                        last_outdoor_ingest_run = now
                    except asyncio.CancelledError:
                        raise
                    except Exception as e:
                        logger.error(f"Outdoor ingest job failed: {str(e)}", exc_info=True)

                # Run anonymous 25-point rain evaluation job every 10 minutes
                if (now - last_outdoor_eval_run).total_seconds() >= OUTDOOR_EVAL_JOB_INTERVAL_SECONDS:
                    try:
                        await run_rain_eval_job()
                        last_outdoor_eval_run = now
                    except asyncio.CancelledError:
                        raise
                    except Exception as e:
                        logger.error(f"Rain eval job failed: {str(e)}", exc_info=True)

                # Run outdoor activity reminder dispatcher every 60 seconds
                if (now - last_outdoor_job_run).total_seconds() >= OUTDOOR_REMINDER_JOB_INTERVAL_SECONDS:
                    try:
                        await run_outdoor_reminder_job()
                        last_outdoor_job_run = now
                    except asyncio.CancelledError:
                        raise
                    except Exception as e:
                        logger.error(f"Outdoor reminder job failed: {str(e)}", exc_info=True)

                # Run daily prediction vs corroborated report calibration log every 24 hours
                if (now - last_calibration_job_run).total_seconds() >= DAILY_CALIBRATION_JOB_INTERVAL_SECONDS:
                    try:
                        await run_daily_calibration_job()
                        last_calibration_job_run = now
                    except asyncio.CancelledError:
                        raise
                    except Exception as e:
                        logger.error(f"Daily calibration job failed: {str(e)}", exc_info=True)

                time_since_run = (now - last_run).total_seconds()
                
                if time_since_run >= interval:
                    logger.info(f"Worker {worker_id} (Leader) initiating prediction cycle.")
                    
                    # Define threshold for partial cycle resume
                    cycle_start_threshold = last_run + timedelta(seconds=interval)
                    
                    async with session_lifecycle() as session:
                        area_repository = get_area_repository(session)
                        active_areas = await area_repository.find_active_areas()
                        
                    logger.info(f"Discovered {len(active_areas)} ACTIVE areas.")
                    
                    cycle_aborted = False
                    for area in active_areas:
                        # 1. Skip if already processed in this cycle (Partial Cycle Failover Resume)
                        if await election.was_area_processed_recently(area.id, cycle_start_threshold):
                            logger.info(f"Skipping area {area.id} - already processed in the current cycle window.")
                            continue
                            
                        # CRITICAL: Verify/renew leadership before processing EACH area
                        still_leader = await election.try_acquire_leadership()
                        if not still_leader:
                            logger.warning(f"Worker {worker_id} lost leadership during cycle! Aborting.")
                            cycle_aborted = True
                            break
                            
                        logger.info(f"Generation started for area: {area.id}")
                        try:
                            async with session_lifecycle() as session:
                                area_repository = get_area_repository(session)
                                from app.persistence.repositories.area_mapping_repository import SQLAreaMappingRepository
                                mapping_repository = SQLAreaMappingRepository(session)
                                service = PredictionGenerationService(session, area_repository, mapping_repository)
                                await service.generate_prediction_for_area(area.id)
                            logger.info(f"Generation succeeded for area: {area.id}")
                        except Exception as e:
                            if isinstance(e, asyncio.CancelledError):
                                raise e
                            logger.error(f"Generation failed for area: {area.id}. Error: {str(e)}", exc_info=True)
                    
                    if not cycle_aborted:
                        # Cycle completed successfully
                        await election.update_last_run()
                        logger.info("Scheduler cycle completed successfully.")
                
            except asyncio.CancelledError:
                raise
            except Exception as e:
                logger.error(f"Unexpected error in scheduler loop: {str(e)}", exc_info=True)
                
            # Wait before next poll
            await asyncio.sleep(POLL_INTERVAL)
            
    except asyncio.CancelledError:
        logger.info(f"Worker {worker_id} scheduler cancelled cleanly.")
        raise
    except Exception as e:
        logger.critical(f"Worker {worker_id} scheduler permanently crashed: {str(e)}", exc_info=True)
        raise
