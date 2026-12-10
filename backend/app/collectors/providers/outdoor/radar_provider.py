"""Abstract RadarProvider interface and RainViewer implementation (O-02).

Verified in O-01 (2026-12-09):
- Public RainViewer API exposes `radar.past` frames only (`radar.nowcast` is empty `[]`).
- Max supported tile zoom is 7 (`MAX_ZOOM = 7`).
- Attribution is mandatory and usage is restricted to personal/educational purposes.
"""
from __future__ import annotations

import logging
import time
from abc import ABC, abstractmethod
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Any, Dict, List, Optional, Tuple

import httpx

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class RadarFrame:
    timestamp: datetime
    path: str
    tile_url_template: str
    frame_type: str = "past"


@dataclass(frozen=True)
class RadarMetadata:
    provider_name: str
    attribution: str
    max_zoom: int
    supports_nowcast: bool
    frames: List[RadarFrame]
    generated_at: datetime
    usage_notice: str


class RadarProvider(ABC):
    """Provider-agnostic interface so radar sources can be swapped cleanly."""

    @abstractmethod
    async def get_radar_metadata(self) -> RadarMetadata:
        """Fetch latest available radar frame metadata."""

    @abstractmethod
    def build_tile_url(self, frame_path: str, z: int, x: int, y: int) -> str:
        """Build tile URL enforcing provider zoom constraints."""


class RainViewerRadarProvider(RadarProvider):
    """RainViewer weather-maps v2 client (past radar only, max zoom 7)."""

    MAPS_URL = "https://api.rainviewer.com/public/weather-maps.json"
    ATTRIBUTION = "Radar data © RainViewer"
    USAGE_NOTICE = (
        "Data radar RainViewer hanya untuk penggunaan pribadi/edukasi, "
        "maksimal zoom 7, tanpa nowcast."
    )
    MAX_ZOOM = 7
    CACHE_TTL_S = 300.0

    _cache: Optional[Tuple[float, RadarMetadata]] = None

    def __init__(self, http_client: Optional[httpx.AsyncClient] = None) -> None:
        self._http_client = http_client

    @classmethod
    def invalidate_cache(cls) -> None:
        cls._cache = None

    @classmethod
    def parse_maps_payload(cls, payload: Dict[str, Any]) -> RadarMetadata:
        host = str(payload.get("host") or "https://tilecache.rainviewer.com").rstrip("/")
        generated_ts = int(payload.get("generated") or 0)
        generated_at = (
            datetime.fromtimestamp(generated_ts, tz=timezone.utc)
            if generated_ts > 0
            else datetime.now(timezone.utc)
        )

        radar = payload.get("radar") or {}
        past_raw = radar.get("past") or []
        frames: List[RadarFrame] = []
        for item in past_raw:
            ts = int(item.get("time") or 0)
            path = str(item.get("path") or "").strip()
            if ts <= 0 or not path:
                continue
            template = f"{host}{path}/256/{{z}}/{{x}}/{{y}}/2/1_1.png"
            frames.append(
                RadarFrame(
                    timestamp=datetime.fromtimestamp(ts, tz=timezone.utc),
                    path=path,
                    tile_url_template=template,
                    frame_type="past",
                )
            )

        return RadarMetadata(
            provider_name="RainViewer",
            attribution=cls.ATTRIBUTION,
            max_zoom=cls.MAX_ZOOM,
            supports_nowcast=False,
            frames=frames,
            generated_at=generated_at,
            usage_notice=cls.USAGE_NOTICE,
        )

    async def get_radar_metadata(self) -> RadarMetadata:
        now = time.monotonic()
        cached = self.__class__._cache
        if cached is not None and now < cached[0]:
            return cached[1]

        if self._http_client is not None:
            resp = await self._http_client.get(self.MAPS_URL)
            resp.raise_for_status()
            metadata = self.parse_maps_payload(resp.json())
        else:
            async with httpx.AsyncClient(timeout=8.0) as client:
                resp = await client.get(self.MAPS_URL)
                resp.raise_for_status()
                metadata = self.parse_maps_payload(resp.json())

        self.__class__._cache = (now + self.CACHE_TTL_S, metadata)
        return metadata

    def build_tile_url(self, frame_path: str, z: int, x: int, y: int) -> str:
        if z < 0 or z > self.MAX_ZOOM:
            raise ValueError(
                f"RainViewer zoom {z} exceeds permitted maximum {self.MAX_ZOOM}."
            )
        clean_path = frame_path.strip()
        if not clean_path.startswith("http"):
            clean_path = f"https://tilecache.rainviewer.com/{clean_path.lstrip('/')}"
        return f"{clean_path.rstrip('/')}/256/{z}/{x}/{y}/2/1_1.png"
