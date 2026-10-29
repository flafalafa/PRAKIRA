"""Email Service — Zero-budget Gmail SMTP for verification and password reset."""
import smtplib
import secrets
import string
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from datetime import datetime, timedelta, timezone
from typing import Optional
from app.config.settings import settings
from app.core.logger import get_logger

logger = get_logger(__name__)


class EmailService:
    """Sends transactional emails via Gmail SMTP (free)."""

    def __init__(self):
        self.host = settings.smtp.host
        self.port = settings.smtp.port
        self.username = settings.smtp.username
        self.password = (
            settings.smtp.password.get_secret_value()
            if settings.smtp.password
            else None
        )
        self.from_email = settings.smtp.from_email or self.username
        self.from_name = settings.smtp.from_name
        self.enabled = settings.smtp.enabled

    @staticmethod
    def generate_verification_code() -> str:
        """Generate a 6-digit numeric verification code."""
        return "".join(secrets.choice(string.digits) for _ in range(6))

    @staticmethod
    def generate_reset_token() -> str:
        """Generate a URL-safe reset token."""
        return secrets.token_urlsafe(32)

    @staticmethod
    def code_expires_at() -> datetime:
        """Verification code expires in 24 hours."""
        return datetime.now(timezone.utc) + timedelta(hours=24)

    @staticmethod
    def reset_token_expires_at() -> datetime:
        """Reset token expires in 1 hour."""
        return datetime.now(timezone.utc) + timedelta(hours=1)

    def _send_email(self, to_email: str, subject: str, html_body: str) -> bool:
        """Send an email via SMTP. Returns True on success."""
        if not self.enabled:
            logger.warning("SMTP is disabled. Email not sent to %s", to_email)
            return False

        if not self.username or not self.password:
            logger.error("SMTP credentials not configured. Cannot send email.")
            return False

        msg = MIMEMultipart("alternative")
        msg["From"] = f"{self.from_name} <{self.from_email}>"
        msg["To"] = to_email
        msg["Subject"] = subject
        msg.attach(MIMEText(html_body, "html"))

        try:
            with smtplib.SMTP(self.host, self.port) as server:
                server.starttls()
                server.login(self.username, self.password)
                server.sendmail(self.from_email, to_email, msg.as_string())
            logger.info("Email sent successfully to %s", to_email)
            return True
        except Exception as e:
            logger.error("Failed to send email to %s: %s", to_email, str(e))
            return False

    def send_verification_email(self, to_email: str, code: str) -> bool:
        """Send a verification code email."""
        html = f"""
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; max-width: 480px; margin: 0 auto; padding: 24px;">
            <h2 style="color: #0F172A;">PRAKIRA — Verifikasi Email</h2>
            <p style="color: #475569; font-size: 15px;">Masukkan kode berikut untuk menyelesaikan pendaftaran:</p>
            <div style="text-align: center; margin: 32px 0;">
                <span style="font-size: 36px; font-weight: 800; letter-spacing: 8px; color: #2563EB; background: #EFF6FF; padding: 16px 32px; border-radius: 12px;">{code}</span>
            </div>
            <p style="color: #94A3B8; font-size: 13px;">Kode ini berlaku selama 24 jam. Jika Anda tidak mendaftar, abaikan email ini.</p>
        </div>
        """
        return self._send_email(
            to_email, "Verifikasi Email PRAKIRA", html
        )

    def send_password_reset_email(self, to_email: str, code: str) -> bool:
        """Send a password reset code email."""
        html = f"""
        <div style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; max-width: 480px; margin: 0 auto; padding: 24px;">
            <h2 style="color: #0F172A;">PRAKIRA — Reset Password</h2>
            <p style="color: #475569; font-size: 15px;">Gunakan kode berikut untuk mereset password Anda:</p>
            <div style="text-align: center; margin: 32px 0;">
                <span style="font-size: 36px; font-weight: 800; letter-spacing: 8px; color: #DC2626; background: #FEF2F2; padding: 16px 32px; border-radius: 12px;">{code}</span>
            </div>
            <p style="color: #94A3B8; font-size: 13px;">Kode ini berlaku selama 1 jam. Jika Anda tidak meminta reset, abaikan email ini.</p>
        </div>
        """
        return self._send_email(
            to_email, "Reset Password PRAKIRA", html
        )
