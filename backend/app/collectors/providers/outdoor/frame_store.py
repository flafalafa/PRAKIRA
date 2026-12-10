"""Zoom-7 Jabodetabek radar mosaic frame store and 5-minute ingest logic (Bagian II.6)."""
from __future__ import annotations

import logging
import os
import time
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Dict, List, Optional, Tuple

import httpx
import numpy as np

from app.collectors.providers.outdoor.radar_provider import (
    RadarProvider,
    RainViewerRadarProvider,
)
from app.domain.outdoor.geo_tiles import (
    RADAR_ZOOM,
    TILE_SIZE,
    covering_tiles_for_bbox,
    meters_per_pixel,
)
from app.domain.outdoor.motion import MotionEstimate, estimate_motion_vector
from app.domain.outdoor.palette import decode_png_tile_to_classes

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class StoredMosaicFrame:
    time_utc: datetime
    classes: np.ndarray  # uint8 0..4 mosaic covering Jabodetabek tiles
    origin_px: Tuple[int, int]
    zoom: int = RADAR_ZOOM
    meters_per_px: float = 1222.0


class RadarFrameStore:
    """In-memory frame store (max 12 frames, preserves old frames on error)."""

    MAX_FRAMES = 12

    _frames_by_ts: Dict[int, StoredMosaicFrame] = {}
    _last_generated: int = 0
    _motion: MotionEstimate = MotionEstimate(
        available=False,
        dx_per_10m=0.0,
        dy_per_10m=0.0,
        consistency=0.0,
        frames_used=0,
        rain_fraction=0.0,
    )
    _ingest_errors_total: int = 0

    @classmethod
    def clear(cls) -> None:
        cls._frames_by_ts.clear()
        cls._last_generated = 0
        cls._motion = MotionEstimate(
            available=False,
            dx_per_10m=0.0,
            dy_per_10m=0.0,
            consistency=0.0,
            frames_used=0,
            rain_fraction=0.0,
        )
        cls._ingest_errors_total = 0

    @classmethod
    def seed_frames_for_testing(
        cls,
        frames: List[StoredMosaicFrame],
    ) -> None:
        cls._frames_by_ts = {
            int(f.time_utc.timestamp()): f for f in frames[-cls.MAX_FRAMES :]
        }
        ordered = cls.get_ordered_frames()
        cls._motion = estimate_motion_vector([f.classes for f in ordered])

    @classmethod
    def get_ordered_frames(cls) -> List[StoredMosaicFrame]:
        return [
            cls._frames_by_ts[k]
            for k in sorted(cls._frames_by_ts.keys())[-cls.MAX_FRAMES :]
        ]

    @classmethod
    def get_latest_frame(cls) -> Optional[StoredMosaicFrame]:
        ordered = cls.get_ordered_frames()
        return ordered[-1] if ordered else None

    @classmethod
    def get_motion(cls) -> MotionEstimate:
        return cls._motion

    @classmethod
    async def ingest_latest(
        cls,
        *,
        provider: Optional[RadarProvider] = None,
        http_client: Optional[httpx.AsyncClient] = None,
    ) -> Dict[str, int | float]:
        """Download missing Jabodetabek zoom-7 tiles, decode classes, update motion."""
        t0 = time.monotonic()
        radar_provider = provider or RainViewerRadarProvider(http_client=http_client)
        contact = os.environ.get("PRAKIRA_CONTACT_EMAIL", "ops@prakira.local")
        headers = {"User-Agent": f"PRAKIRA/1.4 (+mailto:{contact})"}

        try:
            meta = await radar_provider.get_radar_metadata()
            gen_epoch = int(meta.generated_at.timestamp())
            if gen_epoch > 0 and gen_epoch == cls._last_generated and cls._frames_by_ts:
                latest = cls.get_latest_frame()
                age_min = (
                    int((datetime.now(timezone.utc) - latest.time_utc).total_seconds() // 60)
                    if latest
                    else -1
                )
                return {
                    "frames_stored": len(cls._frames_by_ts),
                    "radar_frame_age_minutes": age_min,
                    "skipped_unchanged": 1,
                }

            tiles = covering_tiles_for_bbox(z=RADAR_ZOOM)
            min_tx = min(tx for tx, _ in tiles)
            max_tx = max(tx for tx, _ in tiles)
            min_ty = min(ty for _, ty in tiles)
            max_ty = max(ty for _, ty in tiles)
            cols = (max_tx - min_tx + 1) * TILE_SIZE
            rows = (max_ty - min_ty + 1) * TILE_SIZE
            origin_px = (min_tx * TILE_SIZE, min_ty * TILE_SIZE)
            mpp = round(meters_per_pixel(), 2)

            target_frames = meta.frames[-cls.MAX_FRAMES :]

            async def _fetch_with(client: httpx.AsyncClient) -> None:
                for rf in target_frames:
                    ts_key = int(rf.timestamp.timestamp())
                    if ts_key in cls._frames_by_ts:
                        continue
                    mosaic = np.zeros((rows, cols), dtype=np.uint8)
                    for tx, ty in tiles:
                        tile_url = radar_provider.build_tile_url(
                            rf.path, RADAR_ZOOM, tx, ty
                        )
                        resp = await client.get(tile_url, headers=headers)
                        resp.raise_for_status()
                        tile_cls = decode_png_tile_to_classes(resp.content)
                        r0 = (ty - min_ty) * TILE_SIZE
                        c0 = (tx - min_tx) * TILE_SIZE
                        mosaic[r0 : r0 + TILE_SIZE, c0 : c0 + TILE_SIZE] = tile_cls

                    cls._frames_by_ts[ts_key] = StoredMosaicFrame(
                        time_utc=rf.timestamp,
                        classes=mosaic,
                        origin_px=origin_px,
                        zoom=RADAR_ZOOM,
                        meters_per_px=mpp,
                    )

            if http_client is not None:
                await _fetch_with(http_client)
            else:
                async with httpx.AsyncClient(timeout=8.0) as client:
                    await _fetch_with(client)

            # Prune older than MAX_FRAMES while keeping newest 12
            sorted_keys = sorted(cls._frames_by_ts.keys())
            for old_k in sorted_keys[: -cls.MAX_FRAMES]:
                cls._frames_by_ts.pop(old_k, None)

            ordered = cls.get_ordered_frames()
            cls._motion = estimate_motion_vector([f.classes for f in ordered])
            cls._last_generated = gen_epoch

            latest = ordered[-1] if ordered else None
            age_min = (
                int((datetime.now(timezone.utc) - latest.time_utc).total_seconds() // 60)
                if latest
                else -1
            )
            duration_ms = round((time.monotonic() - t0) * 1000, 1)
            logger.info(
                "Radar ingest cycle succeeded",
                extra={
                    "frames_stored": len(ordered),
                    "radar_frame_age_minutes": age_min,
                    "motion_available": cls._motion.available,
                    "duration_ms": duration_ms,
                    "radar_ingest_errors_total": cls._ingest_errors_total,
                },
            )
            return {
                "frames_stored": len(ordered),
                "radar_frame_age_minutes": age_min,
                "skipped_unchanged": 0,
            }
        except Exception as exc:
            # Never clear existing frames on download error
            cls._ingest_errors_total += 1
            logger.warning(
                "Radar ingest failed; keeping cached frames",
                extra={
                    "error": str(exc),
                    "frames_retained": len(cls._frames_by_ts),
                    "radar_ingest_errors_total": cls._ingest_errors_total,
                },
            )
            return {
                "frames_stored": len(cls._frames_by_ts),
                "radar_ingest_errors_total": cls._ingest_errors_total,
            }
