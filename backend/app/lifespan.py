"""Application lifespan configuration."""
import logging
import asyncio
from contextlib import asynccontextmanager
from fastapi import FastAPI
from sqlalchemy import text
from app.persistence.engine import engine_manager
from app.scheduler.tasks import run_prediction_scheduler

logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Manage application startup and shutdown events."""
    # Import orchestrator to trigger module-level EngineRegistry.register() calls.
    # This ensures weather, hydrology, and radar engines are registered before
    # any request reaches DecisionWorkflow.execute().
    import app.decision.orchestrator.orchestrator  # noqa: F401
    logger.info("Decision Engines registered via orchestrator bootstrap.")

    logger.info("Application Started")
    
    # --- Continuous Heartbeat Election Scheduler ---
    logger.info("Starting prediction scheduler background task (Continuous Heartbeat Election).")
    scheduler_task = asyncio.create_task(run_prediction_scheduler())
    # -----------------------------------------------
    
    yield
    
    logger.info("Application Stopped")
    
    # --- Clean up scheduler ---
    logger.info("Shutting down scheduler task.")
    if scheduler_task and not scheduler_task.done():
        scheduler_task.cancel()
        try:
            await scheduler_task
        except asyncio.CancelledError:
            pass
        except Exception as e:
            logger.error(f"Error during scheduler task shutdown: {str(e)}")
    # -------------------------
