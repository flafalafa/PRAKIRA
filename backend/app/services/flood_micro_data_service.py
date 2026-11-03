"""Service & Ingestion Pipeline untuk Bank Data Titik Banjir Mikro (per RT/RW).

Mendukung 5 pilar sumber data:
1. Jakarta Open Data (data.jakarta.go.id) - Dataset Kejadian Bencana Banjir per RW
2. PetaBencana.id API (data.petabencana.id/reports) - Laporan Geospasial Terverifikasi BPBD
3. Badan Informasi Geospasial (DEMNAS 8-Meter) - Analisis Topografi Cekungan Mikro (Depression Sinks)
4. Dokumen Kajian Risiko Bencana (KRB) Pemkot/Pemkab Bodetabek
5. Crowdsourcing Lapor Banjir Komunitas Warga PRAKIRA
"""
import logging
from typing import List, Dict, Any, Optional
from datetime import datetime

logger = logging.getLogger(__name__)

class FloodMicroDataService:
    """Mengelola bank data titik banjir level RT/RW dan integrasi multi-source."""

    JAKARTA_OPEN_DATA_URL = "https://data.jakarta.go.id/dataset/data-kejadian-bencana-banjir-di-provinsi-dki-jakarta"
    PETABENCANA_API_ENDPOINT = "https://data.petabencana.id/reports"

    @classmethod
    async def parse_jakarta_open_data_record(cls, row: Dict[str, Any]) -> Dict[str, Any]:
        """Melakukan mapping format row Open Data Jakarta (CSV/JSON) ke skema mikro PRAKIRA.
        
        Kolom standar:
        - kelurahan: str
        - rw: str (cth: 'RW 08')
        - jumlah_rt: int
        - ketinggian_air_min: float (cm)
        - ketinggian_air_max: float (cm)
        - tanggal_kejadian: str
        - lama_genangan_jam: float
        - penyebab: str
        """
        kelurahan = str(row.get("kelurahan", "")).strip()
        rw = str(row.get("rw", "")).strip()
        min_depth = float(row.get("ketinggian_air_min", 0.0) or 0.0)
        max_depth = float(row.get("ketinggian_air_max", 0.0) or min_depth)
        avg_depth = (min_depth + max_depth) / 2.0 if (min_depth + max_depth) > 0 else 30.0

        tier = "RENDAH"
        if max_depth >= 80.0:
            tier = "TINGGI"
        elif max_depth >= 40.0:
            tier = "SEDANG"

        return {
            "kelurahan": kelurahan,
            "rw": rw,
            "rt_count": int(row.get("jumlah_rt", 1) or 1),
            "historical_avg_depth_cm": avg_depth,
            "historical_max_depth_cm": max_depth,
            "vulnerability_tier": tier,
            "source": "JakartaOpenData_BPBD",
            "ingested_at": datetime.now().isoformat(),
        }

    @classmethod
    def calculate_topographic_sink_risk(cls, elevation_diff_masl: float, slope_degrees: float) -> float:
        """Menghitung skor kerentanan genangan mikro berdasarkan data DEMNAS 8m BIG.
        
        Semakin dalam cekungan relatif terhadap kontur sekeliling (depression bowl)
        dan semakin landai lerengnya (slope < 2°), maka air hujan akan terjebak lebih lama.
        Skor: 0.0 (Aman) hingga 1.0 (Cekungan Sangat Rentan).
        """
        # Semakin negatif atau dalam cekungannya relatif terhadap rata-rata sekeliling
        sink_depth_factor = min(1.0, max(0.0, elevation_diff_masl / 2.5))
        slope_factor = 1.0 - min(1.0, max(0.0, slope_degrees / 5.0))
        risk_score = (0.7 * sink_depth_factor) + (0.3 * slope_factor)
        return round(risk_score, 2)

