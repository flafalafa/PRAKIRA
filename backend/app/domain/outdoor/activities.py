"""Outdoor activity profiles and rain intensity class labels (Bagian II.3)."""
from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List


CLASS_LABELS: Dict[int, str] = {
    0: "Tidak hujan",
    1: "Ringan",
    2: "Sedang",
    3: "Lebat",
    4: "Sangat lebat",
}


@dataclass(frozen=True)
class ActivityProfile:
    key: str
    label: str
    durations_min: List[int]
    default_duration_min: int
    threshold_class: int
    buffer_min: int
    static_advice: str


ACTIVITY_PROFILES: Dict[str, ActivityProfile] = {
    "run": ActivityProfile(
        key="run",
        label="Lari",
        durations_min=[30, 45, 60, 90],
        default_duration_min=45,
        threshold_class=2,
        buffer_min=10,
        static_advice="Bawa jas hujan tipis bila rentang mepet.",
    ),
    "walk": ActivityProfile(
        key="walk",
        label="Jalan santai",
        durations_min=[30, 45, 60, 90],
        default_duration_min=45,
        threshold_class=2,
        buffer_min=10,
        static_advice="Pilih rute yang punya tempat berteduh.",
    ),
    "bike": ActivityProfile(
        key="bike",
        label="Bersepeda",
        durations_min=[30, 60, 90, 120],
        default_duration_min=60,
        threshold_class=1,
        buffer_min=15,
        static_advice="Jalan licin lebih cepat dari hujan terlihat; kurangi kecepatan.",
    ),
    "hike": ActivityProfile(
        key="hike",
        label="Hiking / camping",
        durations_min=[60, 90, 120, 180],
        default_duration_min=120,
        threshold_class=1,
        buffer_min=30,
        static_advice=(
            "Jauhi sungai dan lembah bila hujan terjadi di hulu. "
            "Hindari lapangan terbuka dan pohon tinggi saat hujan deras."
        ),
    ),
}
