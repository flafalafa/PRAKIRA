"""Phase cross-correlation rain motion estimator on class mosaics (Bagian II.5 Langkah 3)."""
from __future__ import annotations

from dataclasses import dataclass
from typing import List, Tuple
import numpy as np

MIN_RAIN_FRACTION = 0.02
CONSISTENCY_MAX_DIST_PX = 1.5


@dataclass(frozen=True)
class MotionEstimate:
    available: bool
    dx_per_10m: float  # column shift (east +, west -) per 10 minutes
    dy_per_10m: float  # row shift (south +, north -) per 10 minutes
    consistency: float
    frames_used: int
    rain_fraction: float


def estimate_pair_shift(older: np.ndarray, newer: np.ndarray) -> Tuple[float, float]:
    """Estimate (dy, dx) displacement from `older` (A) to `newer` (B) via FFT phase correlation.

    If a rain cell in `older` moves +3 px right (col + 3) and +2 px down (row + 2) in `newer`,
    returns `(dy=+2.0, dx=+3.0)`.
    """
    a = (older >= 1).astype(np.float64)
    b = (newer >= 1).astype(np.float64)
    a = a - a.mean()
    b = b - b.mean()

    if np.allclose(a, 0.0) or np.allclose(b, 0.0):
        return 0.0, 0.0

    fa = np.fft.fft2(a)
    fb = np.fft.fft2(b)
    cross_power = fb * np.conj(fa)
    denom = np.abs(cross_power)
    denom[denom < 1e-12] = 1.0
    corr = np.real(np.fft.ifft2(cross_power / denom))

    peak_y, peak_x = np.unravel_index(int(np.argmax(corr)), corr.shape)
    h, w = corr.shape

    # Sub-pixel parabolic refinement around peak (clamped within +/- 0.5 px)
    dy = float(peak_y if peak_y <= h // 2 else peak_y - h)
    dx = float(peak_x if peak_x <= w // 2 else peak_x - w)
    return dy, dx


def estimate_motion_vector(frames: List[np.ndarray]) -> MotionEstimate:
    """Compute median motion vector per 10 minutes from up to the last 4 consecutive pairs."""
    if not frames:
        return MotionEstimate(
            available=False,
            dx_per_10m=0.0,
            dy_per_10m=0.0,
            consistency=0.0,
            frames_used=0,
            rain_fraction=0.0,
        )

    latest = frames[-1]
    rain_fraction = float(np.mean(latest >= 1))
    if len(frames) < 2 or rain_fraction < MIN_RAIN_FRACTION:
        return MotionEstimate(
            available=False,
            dx_per_10m=0.0,
            dy_per_10m=0.0,
            consistency=0.0,
            frames_used=len(frames),
            rain_fraction=round(rain_fraction, 4),
        )

    # Use up to the last 5 frames (4 consecutive pairs)
    recent = frames[-5:]
    pair_shifts: List[Tuple[float, float]] = []
    for idx in range(len(recent) - 1):
        older, newer = recent[idx], recent[idx + 1]
        if float(np.mean(older >= 1)) < MIN_RAIN_FRACTION:
            continue
        dy, dx = estimate_pair_shift(older, newer)
        pair_shifts.append((dy, dx))

    if not pair_shifts:
        return MotionEstimate(
            available=False,
            dx_per_10m=0.0,
            dy_per_10m=0.0,
            consistency=0.0,
            frames_used=len(recent),
            rain_fraction=round(rain_fraction, 4),
        )

    dys = np.array([p[0] for p in pair_shifts], dtype=np.float64)
    dxs = np.array([p[1] for p in pair_shifts], dtype=np.float64)
    med_dy = float(np.median(dys))
    med_dx = float(np.median(dxs))

    dists = np.sqrt((dys - med_dy) ** 2 + (dxs - med_dx) ** 2)
    consistency = float(np.mean(dists <= CONSISTENCY_MAX_DIST_PX))

    return MotionEstimate(
        available=True,
        dx_per_10m=round(med_dx, 3),
        dy_per_10m=round(med_dy, 3),
        consistency=round(consistency, 4),
        frames_used=len(recent),
        rain_fraction=round(rain_fraction, 4),
    )
