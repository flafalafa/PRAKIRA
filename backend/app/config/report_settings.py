"""Configurable constants for Citizen Flood Reports (Lampiran A3)."""
from functools import lru_cache
from typing import Dict, Tuple
from pydantic_settings import BaseSettings, SettingsConfigDict


LEVEL_MAPPING: Dict[int, Tuple[str, int]] = {
    0: ("Kering", 0),
    1: ("Semata kaki", 5),
    2: ("Setinggi betis", 20),
    3: ("Setinggi lutut", 40),
    4: ("Setinggi paha/pinggang", 75),
    5: ("Di atas pinggang", 120),
}


class ReportSettings(BaseSettings):
    """Tunable constants for citizen report validation, trust, and corroboration."""

    model_config = SettingsConfigDict(
        env_prefix="REPORT__",
        env_file=".env",
        extra="ignore",
        case_sensitive=False,
    )

    max_reports_per_hour: int = 6
    min_distance_same_user_m: float = 100.0
    min_interval_same_user_minutes: int = 5
    max_observed_age_hours: int = 3
    max_observed_future_minutes: int = 2
    expire_after_hours: int = 6
    auto_hide_flag_count: int = 3

    corroboration_radius_m: float = 300.0
    corroboration_window_minutes: int = 60
    corroboration_min_supporters: int = 2
    receded_expire_confirmations: int = 2

    photo_max_bytes: int = 2 * 1024 * 1024
    photo_max_side_px: int = 1600
    photo_webp_quality: int = 80
    photo_retention_days: int = 90
    photo_storage_root: str = "/data/report_photos"

    # Jabodetabek geofence bounding box (Lampiran A2)
    jabodetabek_min_lat: float = -6.80
    jabodetabek_max_lat: float = -5.90
    jabodetabek_min_lng: float = 106.30
    jabodetabek_max_lng: float = 107.30

    def is_in_jabodetabek(self, lat: float, lng: float) -> bool:
        return (
            self.jabodetabek_min_lat <= lat <= self.jabodetabek_max_lat
            and self.jabodetabek_min_lng <= lng <= self.jabodetabek_max_lng
        )


@lru_cache()
def get_report_settings() -> ReportSettings:
    return ReportSettings()
