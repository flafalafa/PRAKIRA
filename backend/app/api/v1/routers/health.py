"""Health Check Router."""
from fastapi import APIRouter, Depends, Response, status
from typing import Dict, Any
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import text

from app.api.v1.schemas.response import SuccessResponse
from app.api.v1.dependencies import get_request_metadata
from app.persistence.dependency import get_session_dependency
from app.core.logger import get_logger

logger = get_logger(__name__)

router = APIRouter(prefix="/health", tags=["Health"])

from app.api.v1.schemas.response import SuccessResponse, ApiMeta

@router.get("", response_model=SuccessResponse[Dict[str, str]])
async def health_check(meta: Dict[str, Any] = Depends(get_request_metadata)):
    """General health check endpoint."""
    return SuccessResponse(
        data={"status": "OK", "service": "PRAKIRA API"},
        meta=ApiMeta(request_id=meta["request_id"]),
        request_id=meta["request_id"]
    )

@router.get("/live", response_model=SuccessResponse[Dict[str, str]])
async def liveness_probe(meta: Dict[str, Any] = Depends(get_request_metadata)):
    """Liveness probe: verifies the application process is running."""
    return SuccessResponse(
        data={"status": "alive", "service": "Flood Guardian API"},
        request_id=meta["request_id"]
    )

@router.get("/ready", response_model=SuccessResponse[Dict[str, str]])
async def readiness_probe(
    response: Response,
    session: AsyncSession = Depends(get_session_dependency),
    meta: Dict[str, Any] = Depends(get_request_metadata)
):
    """Readiness probe: verifies the application can connect to required services like PostgreSQL."""
    try:
        # Lightweight query to check DB connectivity
        await session.execute(text("SELECT 1"))
        return SuccessResponse(
            data={"status": "ready", "database": "connected"},
            request_id=meta["request_id"]
        )
    except Exception as e:
        logger.error(f"Readiness probe failed: {str(e)}")
        response.status_code = status.HTTP_503_SERVICE_UNAVAILABLE
        return SuccessResponse(
            data={"status": "not_ready", "database": "unavailable"},
            request_id=meta["request_id"]
        )
