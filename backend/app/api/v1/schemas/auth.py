"""Authentication Schemas."""
from pydantic import BaseModel, Field
from typing import Optional


class LoginRequest(BaseModel):
    """Request schema for login (email-based)."""
    email: str = Field(..., description="User's email address")
    password: str = Field(..., description="User's password")
    device_name: Optional[str] = Field(None, max_length=255)
    device_platform: Optional[str] = Field(None, max_length=32)
    os_version: Optional[str] = Field(None, max_length=128)
    app_version: Optional[str] = Field(None, max_length=64)


class RegisterRequest(BaseModel):
    """Request schema for registration."""
    email: str = Field(..., description="User's email address")
    password: str = Field(..., min_length=8, description="Password (min 8 characters)")
    full_name: str = Field(..., description="User's full name")


class VerifyEmailRequest(BaseModel):
    """Request schema for email verification."""
    email: str = Field(..., description="User's email address")
    code: str = Field(..., min_length=6, max_length=6, description="6-digit verification code")


class ResendVerifyRequest(BaseModel):
    """Request schema for resending verification code."""
    email: str = Field(..., description="User's email address")


class ForgotPasswordRequest(BaseModel):
    """Request schema for password reset request."""
    email: str = Field(..., description="User's email address")


class ResetPasswordRequest(BaseModel):
    """Request schema for password reset."""
    email: str = Field(..., description="User's email address")
    code: str = Field(..., description="Reset code from email")
    new_password: str = Field(..., min_length=8, description="New password (min 8 characters)")


class RefreshRequest(BaseModel):
    """Request schema for token refresh."""
    refresh_token: str = Field(..., description="Valid refresh token")


class TokenResponse(BaseModel):
    """Response schema for authentication tokens."""
    access_token: str = Field(..., description="JWT Access Token")
    refresh_token: str = Field(..., description="JWT Refresh Token")
    token_type: str = Field(default="bearer", description="Token type")
    access_token_expires_in: int = Field(..., description="Access token expiration in seconds")


class MessageResponse(BaseModel):
    """Generic message response."""
    message: str = Field(..., description="Status message")


class SSOLoginRequest(BaseModel):
    """Request schema for SSO login / registration."""
    provider: str = Field(..., description="SSO Provider: 'google' or 'apple'")
    id_token: str = Field(..., description="OIDC ID Token from SSO provider")
    email: str = Field(..., description="User's email from SSO profile")
    full_name: str = Field(..., description="User's full name from SSO profile")
    avatar_url: Optional[str] = Field(None, description="Optional profile photo URL")
    device_name: Optional[str] = Field(None, max_length=255)
    device_platform: Optional[str] = Field(None, max_length=32)
    os_version: Optional[str] = Field(None, max_length=128)
    app_version: Optional[str] = Field(None, max_length=64)


class SSOTokenResponse(TokenResponse):
    """Response schema for SSO authentication including profile details."""
    full_name: str = Field(..., description="Registered user's full name")
    email: str = Field(..., description="User email")
    provider: str = Field(..., description="SSO provider used")
