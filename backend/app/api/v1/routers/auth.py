"""Authentication Router."""
from fastapi import APIRouter, Depends, Request
from typing import Dict, Any, Optional
from app.api.v1.schemas.response import SuccessResponse
from app.api.v1.schemas.auth import (
    LoginRequest,
    RegisterRequest,
    VerifyEmailRequest,
    ResendVerifyRequest,
    ForgotPasswordRequest,
    ResetPasswordRequest,
    RefreshRequest,
    TokenResponse,
    MessageResponse,
    SSOLoginRequest,
    SSOTokenResponse,
)
from app.api.v1.dependencies import get_request_metadata
from app.api.v1.services.auth_service import AuthService
from app.api.v1.services.login_audit_service import LoginAuditService
from app.persistence.dependency import get_session_dependency
from app.persistence.repositories.user_repository import SQLAlchemyUserRepository
from sqlalchemy.ext.asyncio import AsyncSession
from app.core.logger import get_logger

logger = get_logger(__name__)

router = APIRouter(prefix="/auth", tags=["Authentication"])


def get_auth_service(session: AsyncSession = Depends(get_session_dependency)) -> AuthService:
    user_repo = SQLAlchemyUserRepository(session)
    return AuthService(user_repo)


# ---------------------------------------------------------------------------
# Register
# ---------------------------------------------------------------------------
@router.post("/register", response_model=SuccessResponse[MessageResponse])
async def register(
    request: RegisterRequest,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Register attempt for: %s", request.email)
    await service.register_user(request.email, request.password, request.full_name)
    return SuccessResponse(
        data=MessageResponse(message="Kode verifikasi telah dikirim ke email Anda"),
        request_id=meta["request_id"],
    )


# ---------------------------------------------------------------------------
# Verify email
# ---------------------------------------------------------------------------
@router.post("/verify-email", response_model=SuccessResponse[TokenResponse])
async def verify_email(
    request: VerifyEmailRequest,
    http_request: Request,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Email verification for: %s", request.email)
    tokens = await service.verify_email(request.email, request.code)
    user = await service.user_repo.get_by_email(request.email)
    if user:
        await _safe_record_login(service, http_request, user.id, "local")
    return SuccessResponse(data=tokens, request_id=meta["request_id"])


# ---------------------------------------------------------------------------
# Resend verification
# ---------------------------------------------------------------------------
@router.post("/resend-verify", response_model=SuccessResponse[MessageResponse])
async def resend_verification(
    request: ResendVerifyRequest,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Resend verification for: %s", request.email)
    await service.resend_verification(request.email)
    return SuccessResponse(
        data=MessageResponse(message="Kode verifikasi telah dikirim ulang"),
        request_id=meta["request_id"],
    )


# ---------------------------------------------------------------------------
# Login (email-based)
# ---------------------------------------------------------------------------
@router.post("/login", response_model=SuccessResponse[TokenResponse])
async def login(
    request: LoginRequest,
    http_request: Request,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Login attempt for: %s", request.email)
    user = await service.authenticate_user(request.email, request.password)
    tokens = service.generate_tokens_for_user(user)
    await _safe_record_login(
        service,
        http_request,
        user.id,
        "local",
        device_name=request.device_name,
        device_platform=request.device_platform,
        os_version=request.os_version,
        app_version=request.app_version,
    )
    return SuccessResponse(data=tokens, request_id=meta["request_id"])


# ---------------------------------------------------------------------------
# Refresh token
# ---------------------------------------------------------------------------
@router.post("/refresh", response_model=SuccessResponse[TokenResponse])
async def refresh_token(
    request: RefreshRequest,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Token refresh attempt")
    tokens = await service.refresh_token(request.refresh_token)
    return SuccessResponse(data=tokens, request_id=meta["request_id"])


# ---------------------------------------------------------------------------
# SSO (Google / Apple)
# ---------------------------------------------------------------------------
@router.post("/sso", response_model=SuccessResponse[SSOTokenResponse])
async def sso_login(
    request: SSOLoginRequest,
    http_request: Request,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    """SSO authentication (Google/Apple). Verifies id_token and JIT-provisions user."""
    logger.info("SSO login attempt for %s via %s", request.email, request.provider)

    user = await service.sso_login_or_provision(
        provider=request.provider,
        id_token=request.id_token,
        email=request.email,
        full_name=request.full_name,
    )

    tokens = service.generate_tokens_for_user(user)
    await _safe_record_login(
        service,
        http_request,
        user.id,
        request.provider,
        device_name=request.device_name,
        device_platform=request.device_platform,
        os_version=request.os_version,
        app_version=request.app_version,
    )

    sso_response = SSOTokenResponse(
        access_token=tokens.access_token,
        refresh_token=tokens.refresh_token,
        token_type=tokens.token_type,
        access_token_expires_in=tokens.access_token_expires_in,
        full_name=user.full_name or request.full_name,
        email=user.email or request.email,
        provider=request.provider,
    )

    return SuccessResponse(data=sso_response, request_id=meta["request_id"])


# ---------------------------------------------------------------------------
# Forgot password
# ---------------------------------------------------------------------------
@router.post("/forgot-password", response_model=SuccessResponse[MessageResponse])
async def forgot_password(
    request: ForgotPasswordRequest,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Password reset request for: %s", request.email)
    await service.request_password_reset(request.email)
    return SuccessResponse(
        data=MessageResponse(message="Instruksi reset telah dikirim jika email terdaftar"),
        request_id=meta["request_id"],
    )


# ---------------------------------------------------------------------------
# Reset password
# ---------------------------------------------------------------------------
@router.post("/reset-password", response_model=SuccessResponse[TokenResponse])
async def reset_password(
    request: ResetPasswordRequest,
    service: AuthService = Depends(get_auth_service),
    meta: Dict[str, Any] = Depends(get_request_metadata),
):
    logger.info("Password reset for: %s", request.email)
    tokens = await service.reset_password(request.email, request.code, request.new_password)
    return SuccessResponse(data=tokens, request_id=meta["request_id"])


async def _safe_record_login(
    service: AuthService,
    http_request: Request,
    user_id: str,
    auth_method: str,
    *,
    device_name: Optional[str] = None,
    device_platform: Optional[str] = None,
    os_version: Optional[str] = None,
    app_version: Optional[str] = None,
) -> None:
    try:
        await LoginAuditService(service.user_repo.session).record_from_request(
            http_request=http_request,
            user_id=user_id,
            auth_method=auth_method,
            device_name=device_name,
            device_platform=device_platform,
            os_version=os_version,
            app_version=app_version,
        )
    except Exception as exc:
        logger.warning("Login audit skipped: %s", exc)
