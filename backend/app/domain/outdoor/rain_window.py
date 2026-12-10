"""Advection, ETA range, confidence, and verdict decision engine (Bagian II.5 Langkah 4–7)."""
from __future__ import annotations

from typing import Any, Dict, List, Optional, Tuple
import numpy as np

from app.domain.outdoor.activities import ACTIVITY_PROFILES, CLASS_LABELS, ActivityProfile
from app.domain.outdoor.geo_tiles import RADAR_ZOOM, lonlat_to_global_px
from app.domain.outdoor.motion import MotionEstimate

TIMELINE_STEPS_MIN: Tuple[int, ...] = (0, 10, 20, 30, 40, 50, 60)


def decide_verdict(
    *,
    rain_now: bool,
    t_first: Optional[int],
    eta_low: Optional[int],
    eta_high: Optional[int],
    duration_min: int,
    buffer_min: int,
    conf_level: str,
    official_warning_active: bool,
    status: str,
) -> str:
    """Exact decision rule from Bagian II.5 Langkah 7."""
    if status == "unavailable":
        return "unavailable"
    if rain_now:
        return "raining_now"

    horizon = duration_min + buffer_min
    if t_first is None:
        verdict = "go" if horizon <= 60 else "tight"
    elif eta_high is not None and eta_high <= duration_min:
        verdict = "wait"
    elif eta_low is not None and eta_low <= horizon:
        verdict = "tight"
    else:
        verdict = "go"

    if verdict == "go" and (conf_level == "rendah" or official_warning_active):
        verdict = "tight"
    return verdict


def _sample_max_3x3(grid: np.ndarray, row_f: float, col_f: float) -> Tuple[int, int]:
    """Return (max_class_in_3x3, rain_cell_pixels_in_7x7) around (row_f, col_f)."""
    h, w = grid.shape
    r = int(round(row_f))
    c = int(round(col_f))
    if r < 0 or r >= h or c < 0 or c >= w:
        return 0, 0

    r0, r1 = max(0, r - 1), min(h, r + 2)
    c0, c1 = max(0, c - 1), min(w, c + 2)
    max_cls = int(np.max(grid[r0:r1, c0:c1]))

    sr0, sr1 = max(0, r - 3), min(h, r + 4)
    sc0, sc1 = max(0, c - 3), min(w, c + 4)
    cell_pixels = int(np.sum(grid[sr0:sr1, sc0:sc1] >= 1))
    return max_cls, cell_pixels


def evaluate_rain_window_from_mosaic(
    *,
    lat: float,
    lng: float,
    profile: ActivityProfile,
    duration_min: int,
    latest_classes: Optional[np.ndarray],
    origin_px: Tuple[int, int],
    data_age_min: Optional[int],
    motion: MotionEstimate,
    official_warning_active: bool,
) -> Dict[str, Any]:
    """Evaluate 60-minute rain window timeline, ETA, confidence, and verdict."""
    # Determine radar status from frame age
    if latest_classes is None or data_age_min is None or data_age_min > 40:
        status = "unavailable"
    elif data_age_min > 20:
        status = "degraded"
    else:
        status = "ok"

    notes: List[str] = ["tidak_memprediksi_sel_baru"]
    if status == "unavailable":
        return {
            "status": "unavailable",
            "verdict": "unavailable",
            "rain_now": {"class": 0, "label": CLASS_LABELS[0]},
            "first_rain": None,
            "clear_after_min": None,
            "timeline": [{"t_min": t, "class": 0} for t in TIMELINE_STEPS_MIN],
            "confidence": {"score": 0.10, "level": "rendah", "reasons": ["radar_tidak_tersedia"]},
            "notes": notes,
        }

    if status == "degraded":
        notes.append("data_radar_tertunda")

    gx, gy = lonlat_to_global_px(lng, lat, z=RADAR_ZOOM)
    local_col = gx - origin_px[0]
    local_row = gy - origin_px[1]

    # Step 3b: No rain detected across region (< 2% pixels)
    now_cls, now_cell_px = _sample_max_3x3(latest_classes, local_row, local_col)
    no_regional_rain = not motion.available and now_cls == 0

    timeline: List[Dict[str, int]] = []
    min_rain_cell_px: Optional[int] = None

    if no_regional_rain:
        notes.append("tidak_ada_hujan_di_radar")
        timeline = [{"t_min": t, "class": 0} for t in TIMELINE_STEPS_MIN]
    else:
        dx = motion.dx_per_10m if motion.available else 0.0
        dy = motion.dy_per_10m if motion.available else 0.0
        for t in TIMELINE_STEPS_MIN:
            factor = t / 10.0
            src_col = local_col - dx * factor
            src_row = local_row - dy * factor
            cls_t, cell_px = _sample_max_3x3(latest_classes, src_row, src_col)
            timeline.append({"t_min": t, "class": cls_t})
            if cls_t >= profile.threshold_class and min_rain_cell_px is None:
                min_rain_cell_px = cell_px

    thr = profile.threshold_class
    rain_now_cls = timeline[0]["class"]
    is_rain_now = rain_now_cls >= thr

    t_first: Optional[int] = None
    if not is_rain_now:
        for pt in timeline[1:]:
            if pt["class"] >= thr:
                t_first = pt["t_min"]
                break

    first_rain_obj: Optional[Dict[str, Any]] = None
    eta_low: Optional[int] = None
    eta_high: Optional[int] = None
    clear_after_min: Optional[int] = None

    if is_rain_now:
        for pt in timeline[1:]:
            if pt["class"] < thr:
                clear_after_min = pt["t_min"]
                break
    elif t_first is not None:
        margin = 5.0 + 0.25 * t_first
        eta_low = max(0, int(round(t_first - margin)))
        eta_high = int(round(t_first + margin))
        after = [pt["class"] for pt in timeline if pt["t_min"] >= t_first]
        peak_cls = max(after) if after else thr
        for pt in timeline:
            if pt["t_min"] > t_first and pt["class"] < thr:
                clear_after_min = pt["t_min"]
                break
        first_rain_obj = {
            "eta_min": t_first,
            "eta_min_low": eta_low,
            "eta_min_high": eta_high,
            "peak_class": peak_cls,
            "peak_label": CLASS_LABELS[peak_cls],
        }

    # Step 6: Confidence score & reasons
    t_ref = t_first if t_first is not None else 30
    score = 0.80 - 0.50 * (t_ref / 60.0)
    reasons: List[str] = []

    if data_age_min > 20:
        score -= 0.15
        reasons.append("data_radar_tertunda")
    if motion.available and motion.consistency >= 0.6:
        reasons.append("gerak_hujan_stabil")
    elif not no_regional_rain:
        score -= 0.15
        reasons.append("gerak_tidak_konsisten")

    if min_rain_cell_px is not None and min_rain_cell_px < 6:
        score -= 0.10
        reasons.append("sel_kecil")
    if status == "degraded":
        score -= 0.10

    upper_cap = 0.60 if no_regional_rain else 0.90
    if no_regional_rain:
        reasons.append("tidak_ada_hujan_di_radar")
    score = round(max(0.10, min(upper_cap, score)), 2)

    if score >= 0.65:
        conf_level = "tinggi"
    elif score >= 0.40:
        conf_level = "sedang"
    else:
        conf_level = "rendah"

    verdict = decide_verdict(
        rain_now=is_rain_now,
        t_first=t_first,
        eta_low=eta_low,
        eta_high=eta_high,
        duration_min=duration_min,
        buffer_min=profile.buffer_min,
        conf_level=conf_level,
        official_warning_active=official_warning_active,
        status=status,
    )

    return {
        "status": status,
        "verdict": verdict,
        "rain_now": {"class": rain_now_cls, "label": CLASS_LABELS[rain_now_cls]},
        "first_rain": first_rain_obj,
        "clear_after_min": clear_after_min,
        "timeline": timeline,
        "confidence": {"score": score, "level": conf_level, "reasons": reasons},
        "notes": notes,
    }
