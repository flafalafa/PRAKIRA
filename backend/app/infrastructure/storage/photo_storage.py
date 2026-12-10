"""Photo Storage & Sanitization Service for Citizen Reports (R-04)."""
import hashlib
import io
import os
import uuid
from datetime import datetime, timedelta, timezone
from typing import Tuple
from PIL import Image, ImageOps, UnidentifiedImageError

from app.config.report_settings import ReportSettings, get_report_settings
from app.core.exceptions import AppException


def is_supported_image_magic(raw_bytes: bytes) -> bool:
    """Validate JPEG or WebP magic bytes (never trust file extension alone)."""
    if len(raw_bytes) < 12:
        return False
    is_jpeg = raw_bytes[:3] == b"\xff\xd8\xff"
    is_webp = raw_bytes[:4] == b"RIFF" and raw_bytes[8:12] == b"WEBP"
    return is_jpeg or is_webp


class PhotoStorageService:
    """Validates, strips EXIF, re-encodes to WebP, and persists report photos."""

    def __init__(self, settings: ReportSettings | None = None):
        self._settings = settings or get_report_settings()

    def process_and_save(
        self, raw_bytes: bytes, now: datetime | None = None
    ) -> Tuple[str, str, int, int, int, str]:
        """Validate, resize, strip EXIF, re-encode to WebP, and write to disk.

        Returns (photo_id, storage_path, width, height, size_bytes, sha256).
        """
        if len(raw_bytes) > self._settings.photo_max_bytes:
            raise AppException(
                error_code="photo_too_large",
                message="Ukuran foto maksimal 2 MB.",
                status_code=413,
            )

        if not is_supported_image_magic(raw_bytes):
            raise AppException(
                error_code="photo_type_unsupported",
                message="Format foto harus JPEG atau WebP yang valid.",
                status_code=415,
            )

        try:
            with Image.open(io.BytesIO(raw_bytes)) as img:
                img = ImageOps.exif_transpose(img)
                if img.mode not in ("RGB", "RGBA"):
                    img = img.convert("RGB")
                max_side = self._settings.photo_max_side_px
                if max(img.width, img.height) > max_side:
                    img.thumbnail((max_side, max_side), Image.Resampling.LANCZOS)

                out_buf = io.BytesIO()
                # Saving a fresh WebP buffer without exif= kwarg strips all EXIF metadata
                img.save(
                    out_buf,
                    format="WEBP",
                    quality=self._settings.photo_webp_quality,
                    method=4,
                )
                processed_bytes = out_buf.getvalue()
                width, height = img.size
        except (UnidentifiedImageError, OSError) as exc:
            raise AppException(
                error_code="photo_type_unsupported",
                message="Berkas gambar tidak valid atau rusak.",
                status_code=415,
            ) from exc

        ts = now or datetime.now(timezone.utc)
        photo_id = str(uuid.uuid4())
        rel_dir = os.path.join(
            self._settings.photo_storage_root,
            f"{ts.year:04d}",
            f"{ts.month:02d}",
        )
        os.makedirs(rel_dir, exist_ok=True)
        storage_path = os.path.join(rel_dir, f"{photo_id}.webp")

        with open(storage_path, "wb") as f:
            f.write(processed_bytes)

        sha256 = hashlib.sha256(processed_bytes).hexdigest()
        return photo_id, storage_path, width, height, len(processed_bytes), sha256

    @staticmethod
    def delete_file_safe(storage_path: str | None) -> None:
        if not storage_path:
            return
        try:
            if os.path.exists(storage_path):
                os.remove(storage_path)
        except OSError:
            pass
