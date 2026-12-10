"""25 fixed anonymous Jabodetabek reference points for Rain Window accuracy evaluation (O-08)."""
from dataclasses import dataclass
from typing import Tuple


@dataclass(frozen=True)
class ReferencePoint:
    point_id: str
    lat: float
    lng: float


JABODETABEK_EVAL_POINTS: Tuple[ReferencePoint, ...] = (
    ReferencePoint("pondok_aren", -6.2665, 106.7042),
    ReferencePoint("pondok_kacang_prima", -6.2568, 106.6871),
    ReferencePoint("bintaro_jaya", -6.2762, 106.7341),
    ReferencePoint("ciputat", -6.3125, 106.7460),
    ReferencePoint("serpong_bsd", -6.3020, 106.6525),
    ReferencePoint("kemang", -6.2607, 106.8143),
    ReferencePoint("tebet", -6.2297, 106.8548),
    ReferencePoint("manggarai", -6.2098, 106.8501),
    ReferencePoint("kampung_melayu", -6.2244, 106.8669),
    ReferencePoint("kalibata", -6.2560, 106.8555),
    ReferencePoint("senayan", -6.2255, 106.8025),
    ReferencePoint("monas_pusat", -6.1754, 106.8272),
    ReferencePoint("kelapa_gading", -6.1574, 106.9056),
    ReferencePoint("pluit", -6.1157, 106.7915),
    ReferencePoint("cengkareng", -6.1489, 106.7327),
    ReferencePoint("kebon_jeruk", -6.1912, 106.7644),
    ReferencePoint("cikarang", -6.2615, 107.1526),
    ReferencePoint("bekasi_barat", -6.2349, 106.9794),
    ReferencePoint("jatiasih", -6.2921, 106.9602),
    ReferencePoint("depok_margonda", -6.3855, 106.8294),
    ReferencePoint("cinere", -6.3328, 106.7830),
    ReferencePoint("cibinong", -6.4817, 106.8421),
    ReferencePoint("bogor_tengah", -6.5971, 106.8060),
    ReferencePoint("tangerang_kota", -6.1783, 106.6319),
    ReferencePoint("karawaci", -6.2156, 106.6094),
)
