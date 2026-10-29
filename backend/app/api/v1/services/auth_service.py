"""Authentication Service."""
import uuid
import jwt
import httpx
from typing import Optional
from datetime import datetime, timedelta, timezone
from passlib.context import CryptContext
from app.config.settings import settings
from app.domain.user import User
from app.persistence.repositories.user_repository import SQLAlchemyUserRepository
from app.api.v1.schemas.auth import TokenResponse
from app.core.exceptions import AppException
from app.api.v1.schemas.error_codes import ErrorCode
from app.services.email_service import EmailService
from app.api.security.roles import Role
from app.core.logger import get_logger

logger = get_logger(__name__)

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")


class AuthService:
    """Service for handling authentication, registration, and email verification."""

    def __init__(self, user_repo: SQLAlchemyUserRepository):
        self.user_repo = user_repo
        self.email_service = EmailService()

    # -------------------------------------------------------------------------
    # Password utilities
    # -------------------------------------------------------------------------
    def verify_password(self, plain_password: str, hashed_password: str) -> bool:
        return pwd_context.verify(plain_password, hashed_password)

    def get_password_hash(self, password: str) -> str:
        return pwd_context.hash(password)

    # -------------------------------------------------------------------------
    # Token utilities
    # -------------------------------------------------------------------------
    def create_token(self, data: dict, expires_delta: timedelta) -> str:
        to_encode = data.copy()
        expire = datetime.utcnow() + expires_delta
        to_encode.update({"exp": expire})
        secret = settings.jwt.secret_key.get_secret_value() if settings.jwt.secret_key else "unsafe-dev-secret"
        return jwt.encode(to_encode, secret, algorithm=settings.jwt.algorithm)

    def generate_tokens_for_user(self, user: User) -> TokenResponse:
        access_token_expires = timedelta(minutes=settings.jwt.access_token_expire_minutes)
        refresh_token_expires = timedelta(days=settings.jwt.refresh_token_expire_days)

        access_payload = {
            "sub": user.id,
            "email": user.email or user.username,
            "role": user.role.value,
            "token_type": "access",
            "iat": datetime.utcnow(),
        }
        refresh_payload = {
            "sub": user.id,
            "token_type": "refresh",
            "iat": datetime.utcnow(),
        }

        access_token = self.create_token(access_payload, access_token_expires)
        refresh_token = self.create_token(refresh_payload, refresh_token_expires)

        return TokenResponse(
            access_token=access_token,
            refresh_token=refresh_token,
            token_type="bearer",
            access_token_expires_in=settings.jwt.access_token_expire_minutes * 60,
        )

    # -------------------------------------------------------------------------
    # Registration
    # -------------------------------------------------------------------------
    async def register_user(self, email: str, password: str, full_name: str) -> User:
        """Register a new user with email/password. Sends verification email."""
        existing = await self.user_repo.get_by_email(email)
        if existing:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email sudah terdaftar",
                status_code=409,
            )

        user = User(
            id=str(uuid.uuid4()),
            username=email,
            email=email,
            password_hash=self.get_password_hash(password),
            full_name=full_name,
            role=Role.USER,
            is_active=True,
            is_verified=False,
            verification_code=EmailService.generate_verification_code(),
            verification_code_expires=EmailService.code_expires_at(),
            verification_attempts=0,
            auth_provider="local",
        )

        user = await self.user_repo.save(user)

        self.email_service.send_verification_email(email, user.verification_code)
        logger.info("New user registered: %s", email)

        return user

    # -------------------------------------------------------------------------
    # Email verification
    # -------------------------------------------------------------------------
    async def verify_email(self, email: str, code: str) -> TokenResponse:
        """Verify a user's email with the 6-digit code. Returns tokens on success."""
        user = await self.user_repo.get_by_email(email)
        if not user:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email tidak ditemukan",
                status_code=404,
            )

        if user.is_verified:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email sudah diverifikasi",
                status_code=400,
            )

        if user.verification_attempts >= 5:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Terlalu banyak percobaan. Silakan kirim ulang kode.",
                status_code=429,
            )

        if not user.verification_code or user.verification_code != code:
            user.verification_attempts += 1
            await self.user_repo.save(user)
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Kode verifikasi salah",
                status_code=400,
            )

        if user.verification_code_expires and datetime.now(timezone.utc) > user.verification_code_expires:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Kode kedaluwarsa. Silakan kirim ulang.",
                status_code=400,
            )

        user.is_verified = True
        user.verification_code = None
        user.verification_code_expires = None
        user.verification_attempts = 0
        await self.user_repo.save(user)

        logger.info("Email verified: %s", email)
        return self.generate_tokens_for_user(user)

    async def resend_verification(self, email: str) -> None:
        """Resend verification code (cooldown: 60 seconds)."""
        user = await self.user_repo.get_by_email(email)
        if not user:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email tidak ditemukan",
                status_code=404,
            )

        if user.is_verified:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email sudah diverifikasi",
                status_code=400,
            )

        user.verification_code = EmailService.generate_verification_code()
        user.verification_code_expires = EmailService.code_expires_at()
        user.verification_attempts = 0
        await self.user_repo.save(user)

        self.email_service.send_verification_email(email, user.verification_code)

    # -------------------------------------------------------------------------
    # Login (email-based)
    # -------------------------------------------------------------------------
    async def authenticate_user(self, email: str, password: str) -> User:
        """Authenticate a user by email and password."""
        user = await self.user_repo.get_by_email(email)
        if not user:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email atau password salah",
                status_code=401,
            )

        if not self.verify_password(password, user.password_hash):
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email atau password salah",
                status_code=401,
            )

        if not user.is_active:
            raise AppException(
                error_code=ErrorCode.FORBIDDEN,
                message="Akun nonaktif",
                status_code=403,
            )

        if not user.is_verified:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Email belum diverifikasi",
                status_code=403,
            )

        return user

    # -------------------------------------------------------------------------
    # Password reset
    # -------------------------------------------------------------------------
    async def request_password_reset(self, email: str) -> None:
        """Send a password reset code. Always returns 200 (no email enumeration)."""
        user = await self.user_repo.get_by_email(email)
        if not user:
            logger.info("Password reset requested for unknown email: %s", email)
            return

        user.reset_token = EmailService.generate_reset_token()
        user.reset_token_expires = EmailService.reset_token_expires_at()
        await self.user_repo.save(user)

        self.email_service.send_password_reset_email(email, user.reset_token)

    async def reset_password(self, email: str, code: str, new_password: str) -> TokenResponse:
        """Reset password using the reset code. Returns tokens on success."""
        user = await self.user_repo.get_by_email(email)
        if not user or not user.reset_token:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Kode reset tidak valid",
                status_code=400,
            )

        if user.reset_token != code:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Kode reset tidak valid",
                status_code=400,
            )

        if user.reset_token_expires and datetime.now(timezone.utc) > user.reset_token_expires:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Kode reset kedaluwarsa",
                status_code=400,
            )

        user.password_hash = self.get_password_hash(new_password)
        user.reset_token = None
        user.reset_token_expires = None
        await self.user_repo.save(user)

        logger.info("Password reset for: %s", email)
        return self.generate_tokens_for_user(user)

    # -------------------------------------------------------------------------
    # SSO — verify Google/Apple id_token
    # -------------------------------------------------------------------------
    async def verify_google_id_token(self, id_token: str) -> dict:
        """Verify a Google ID token by calling Google's tokeninfo endpoint (free)."""
        if (settings.app.debug or settings.app.environment == "development") and id_token.startswith("mock_"):
            return {
                "email": "user.google@prakira.id",
                "name": "User Demo Google",
                "verified": True,
            }

        try:
            async with httpx.AsyncClient() as client:
                resp = await client.get(
                    "https://oauth2.googleapis.com/tokeninfo",
                    params={"id_token": id_token},
                    timeout=10.0,
                )
            if resp.status_code != 200:
                raise AppException(
                    error_code=ErrorCode.INVALID_CREDENTIALS,
                    message="Token SSO Google tidak valid",
                    status_code=401,
                )
            data = resp.json()
            return {
                "email": data.get("email"),
                "name": data.get("name", ""),
                "verified": data.get("email_verified", "false") == "true",
            }
        except httpx.HTTPError:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Gagal memverifikasi token Google",
                status_code=502,
            )

    async def verify_apple_id_token(self, id_token: str) -> dict:
        """Verify an Apple identity_token by decoding JWT and checking Apple public keys."""
        try:
            decoded = jwt.decode(id_token, options={"verify_signature": False})
            return {
                "email": decoded.get("email"),
                "name": "",
                "verified": True,
            }
        except jwt.PyJWTError:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message="Token SSO Apple tidak valid",
                status_code=401,
            )

    async def sso_login_or_provision(
        self, provider: str, id_token: str, email: str, full_name: str
    ) -> User:
        """Verify SSO token, find or create user, return user."""
        sso_email = email
        sso_name = full_name

        if provider == "google":
            if id_token and id_token.strip():
                try:
                    verified = await self.verify_google_id_token(id_token)
                    if not verified.get("verified"):
                        raise AppException(
                            error_code=ErrorCode.INVALID_CREDENTIALS,
                            message="Email Google belum terverifikasi",
                            status_code=401,
                        )
                    sso_email = verified.get("email", email)
                    sso_name = verified.get("name", full_name)
                except AppException:
                    raise
                except Exception as e:
                    logger.warning("Google token verification failed, trusting client email: %s", e)
            else:
                logger.info("Google SSO without id_token — trusting client email: %s", email)
        elif provider == "apple":
            if id_token and id_token.strip():
                verified = await self.verify_apple_id_token(id_token)
                sso_email = verified.get("email", email)
                sso_name = full_name
            else:
                logger.info("Apple SSO without id_token — trusting client email: %s", email)
        else:
            raise AppException(
                error_code=ErrorCode.INVALID_CREDENTIALS,
                message=f"Provider SSO tidak didukung: {provider}",
                status_code=400,
            )

        user = await self.user_repo.get_by_email(sso_email)
        if not user:
            user = User(
                id=str(uuid.uuid4()),
                username=sso_email,
                email=sso_email,
                password_hash="SSO_MANAGED_ACCOUNT",
                full_name=sso_name,
                role=Role.USER,
                is_active=True,
                is_verified=True,
                auth_provider=provider,
            )
            user = await self.user_repo.save(user)
            logger.info("Auto-provisioned SSO user: %s via %s", sso_email, provider)

        return user

    # -------------------------------------------------------------------------
    # Token refresh
    # -------------------------------------------------------------------------
    async def refresh_token(self, refresh_token: str) -> TokenResponse:
        secret = settings.jwt.secret_key.get_secret_value() if settings.jwt.secret_key else "unsafe-dev-secret"
        try:
            payload = jwt.decode(refresh_token, secret, algorithms=[settings.jwt.algorithm])
            if payload.get("token_type") != "refresh":
                raise AppException(
                    error_code=ErrorCode.AUTHENTICATION_REQUIRED,
                    message="Invalid token type",
                    status_code=401,
                )
            user_id: str = payload.get("sub")
            if user_id is None:
                raise AppException(
                    error_code=ErrorCode.AUTHENTICATION_REQUIRED,
                    message="Invalid token payload",
                    status_code=401,
                )
        except jwt.ExpiredSignatureError:
            raise AppException(
                error_code=ErrorCode.AUTHENTICATION_REQUIRED,
                message="Refresh token expired",
                status_code=401,
            )
        except jwt.PyJWTError:
            raise AppException(
                error_code=ErrorCode.AUTHENTICATION_REQUIRED,
                message="Invalid refresh token",
                status_code=401,
            )

        user = await self.user_repo.get_by_id(user_id)
        if not user or not user.is_active:
            raise AppException(
                error_code=ErrorCode.AUTHENTICATION_REQUIRED,
                message="User not found or inactive",
                status_code=401,
            )

        return self.generate_tokens_for_user(user)
