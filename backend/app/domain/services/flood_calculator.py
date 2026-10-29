"""Explainable Flood Likelihood Calculator combining hydrology telemetry and weather forecast."""
import math
from typing import List, Tuple, Dict, Any, Optional
from pydantic import BaseModel
from app.collectors.providers.dsda.client import WaterGateStationData
from app.collectors.providers.weather.service import LiveWeatherData

def haversine_distance_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    p = 0.017453292519943295  # pi / 180
    a = 0.5 - math.cos((lat2 - lat1) * p) / 2 + math.cos(lat1 * p) * math.cos(lat2 * p) * (1 - math.cos((lon2 - lon1) * p)) / 2
    return 12742.0 * math.asin(math.sqrt(a))  # 2 * R

class FloodLikelihoodResult(BaseModel):
    flood_probability_percent: float
    warning_tier: str  # "RENDAH", "WASPADA", "BAHAYA"
    status_badge: str  # e.g., "STATUS: SIAGA 3"
    headline: str  # e.g., "Waspada Banjir"
    primary_station_name: str
    primary_station_water_level_cm: float
    primary_station_trend: str
    summary_text: str  # e.g., "Pintu Air Manggarai: 820 cm (Naik)"
    eta_text: str
    estimated_depth_text: str
    is_evacuation_alert: bool
    contributing_factors: List[str]
    evacuation_checklist: List[str]
    # 1-Hour AI Prediction & Hydrodynamic Flow Metrics
    is_flood_within_1h: bool = False
    prediction_1h_label: str = "Diprediksi Aman dalam 1 Jam Kedepan"
    prediction_1h_explanation: str = "Debit aliran sungai dan curah hujan terpantau terkendali."
    flow_velocity_mps: float = 1.0
    transit_time_minutes: int = 60
    nearest_watergate_distance_km: float = 0.0
    rainfall_next_1h_mm: float = 0.0

class FloodLikelihoodCalculator:
    """Calculates transparent, explainable flood probability based on real telemetry."""

    @classmethod
    def calculate(
        cls,
        area_lat: float,
        area_lon: float,
        area_name: str,
        stations: List[WaterGateStationData],
        weather: LiveWeatherData,
    ) -> FloodLikelihoodResult:
        if not stations:
            return cls._default_safe_result(area_name)

        # Filter operational stations with valid water levels
        operational_stations = [s for s in stations if s.water_level_cm > 0.0]
        eval_stations = operational_stations if operational_stations else stations

        scored_stations = []
        katulampa = None
        depok = None
        manggarai = None

        for s in stations:
            if "KATULAMPA" in s.station_name.upper():
                katulampa = s
            elif "DEPOK" in s.station_name.upper():
                depok = s
            elif "MANGGARAI" in s.station_name.upper():
                manggarai = s

        for s in eval_stations:
            dist = haversine_distance_km(area_lat, area_lon, s.latitude, s.longitude) if (s.latitude and s.longitude) else 999.0
            scored_stations.append((dist, s))

        scored_stations.sort(key=lambda x: x[0])
        nearest_dist, primary_station = scored_stations[0]

        # 2. Base score from station status
        contributing_factors: List[str] = []
        score = 15.0

        if primary_station.status_tier == "SIAGA 1":
            score = 85.0
            contributing_factors.append(f"{primary_station.station_name} mencapai level darurat SIAGA 1 ({int(primary_station.water_level_cm)} cm).")
        elif primary_station.status_tier == "SIAGA 2":
            score = 65.0
            contributing_factors.append(f"{primary_station.station_name} berada dalam ambang SIAGA 2 ({int(primary_station.water_level_cm)} cm).")
        elif primary_station.status_tier == "SIAGA 3":
            score = 45.0
            contributing_factors.append(f"{primary_station.station_name} dalam status SIAGA 3 ({int(primary_station.water_level_cm)} cm melewati batas normal).")
        else:
            # Check ratio to Siaga 3
            if primary_station.threshold_siaga3 > 0:
                ratio = primary_station.water_level_cm / primary_station.threshold_siaga3
                if ratio > 0.85:
                    score += 15.0
                    contributing_factors.append(f"Tinggi air mendekati batas Siaga 3 ({int(primary_station.water_level_cm)} cm).")
            contributing_factors.append(f"Tinggi air {primary_station.station_name} terpantau normal ({int(primary_station.water_level_cm)} cm).")

        # 3. Water level trend impact
        if primary_station.trend == "NAIK":
            score += 10.0
            contributing_factors.append("Tren debit air meningkat dibandingkan pemantauan 1 jam sebelumnya.")
        elif primary_station.trend == "TURUN":
            score -= 5.0
            contributing_factors.append("Tren debit air terpantau mulai berangsur surut.")

        # 4. Upstream impact (Katulampa & Depok)
        if katulampa and katulampa.status_tier in ["SIAGA 1", "SIAGA 2", "SIAGA 3"]:
            score += 15.0
            contributing_factors.append(f"Debit kiriman hulu ({katulampa.station_name} {katulampa.status_tier}) mengalir menuju hilir Jakarta.")
        if depok and depok.status_tier in ["SIAGA 1", "SIAGA 2"]:
            score += 15.0
            contributing_factors.append(f"Pos Pantau Depok mencatat status {depok.status_tier}.")

        # 5. Local rain intensity impact
        if weather.precipitation_rate_mm_h >= 20.0:
            score += 18.0
            contributing_factors.append(f"Curah hujan lebat lokal terpantau tinggi ({weather.precipitation_rate_mm_h} mm/jam).")
        elif weather.precipitation_rate_mm_h >= 5.0:
            score += 8.0
            contributing_factors.append(f"Curah hujan lokal sedang ({weather.precipitation_rate_mm_h} mm/jam).")

        # Clamp score
        final_probability = max(5.0, min(98.0, round(score, 1)))

        # 6. Hydrodynamic Flow Velocity and Hydraulic Transit Time
        # Baseline river flow velocity in m/s (Ciliwung, Cisadane, Angke, Kali Bekasi)
        base_v = 1.0  # m/s in normal conditions
        if primary_station.status_tier == "SIAGA 1":
            base_v = 2.4
        elif primary_station.status_tier == "SIAGA 2":
            base_v = 2.0
        elif primary_station.status_tier == "SIAGA 3":
            base_v = 1.5
        elif primary_station.trend == "NAIK":
            base_v += 0.3

        if weather.precipitation_rate_mm_h >= 20.0:
            base_v += 0.3

        flow_velocity_mps = round(base_v, 2)
        flow_velocity_kmh = flow_velocity_mps * 3.6

        # Hydraulic transit time from primary station to user location
        dist_km = round(nearest_dist, 2)
        if flow_velocity_kmh > 0:
            raw_transit_min = (dist_km / flow_velocity_kmh) * 60.0
            transit_time_minutes = max(10, min(720, int(round(raw_transit_min))))
        else:
            transit_time_minutes = 60

        # Next 1 hour forecast rainfall from weather service
        if weather.hourly_forecasts and len(weather.hourly_forecasts) > 1:
            rainfall_next_1h_mm = round(weather.hourly_forecasts[1].rainfall_mm, 1)
        else:
            rainfall_next_1h_mm = round(weather.precipitation_rate_mm_h, 1)

        # 7. AI 1-Hour Flood Prediction Logic
        # A flood is predicted within 1 hour if:
        # A) Heavy local rain (>= 20 mm/h) or forecasted next 1h (>= 20 mm/h)
        # B) Primary river station in SIAGA 1/2 with transit time <= 75 mins
        # C) Composite probability >= 68%
        is_flood_within_1h = False
        if weather.precipitation_rate_mm_h >= 20.0 or rainfall_next_1h_mm >= 20.0:
            is_flood_within_1h = True
        elif primary_station.status_tier in ["SIAGA 1", "SIAGA 2"] and transit_time_minutes <= 75:
            is_flood_within_1h = True
        elif final_probability >= 68.0:
            is_flood_within_1h = True

        if is_flood_within_1h:
            prediction_1h_label = "⚠️ POTENSI BANJIR DALAM 1 JAM KEDEPAN"
            prediction_1h_explanation = (
                f"Curah hujan terpantau {weather.precipitation_rate_mm_h} mm/jam "
                f"(estimasi akumulasi 1 jam: {rainfall_next_1h_mm} mm). "
                f"Debit air dari {primary_station.station_name} (jarak {dist_km} km) "
                f"bergerak dengan kecepatan {flow_velocity_mps} m/dtk, estimasi tiba ~{transit_time_minutes} menit."
            )
        elif final_probability >= 35.0:
            prediction_1h_label = "⚡ WASPADA DALAM 1-2 JAM KEDEPAN"
            prediction_1h_explanation = (
                f"Status {primary_station.status_tier} di {primary_station.station_name} (jarak {dist_km} km, arus {flow_velocity_mps} m/dtk). "
                f"Prakiraan hujan 1 jam: {rainfall_next_1h_mm} mm. Pantau kemungkinan genangan di cekungan."
            )
        else:
            prediction_1h_label = "✅ DIPREDIKSI AMAN DALAM 1 JAM KEDEPAN"
            prediction_1h_explanation = (
                f"Curah hujan ({weather.precipitation_rate_mm_h} mm/jam) dan debit air dari pos terdekat "
                f"{primary_station.station_name} ({dist_km} km) terpantau normal ({flow_velocity_mps} m/dtk)."
            )

        # 8. Determine Warning Tier and Headline
        if final_probability >= 70.0:
            tier = "BAHAYA"
            headline = "Bahaya Banjir!"
            badge = "STATUS: SIAGA 1" if primary_station.status_tier == "SIAGA 1" else "STATUS: SIAGA 2"
            eta_text = "Air Diperkirakan Meluap dalam < 1 Jam"
            depth_text = "50 - 120 cm"
            is_evac = True
            checklist = [
                "SEGERA evakuasi mandiri ke tempat atau lantai yang lebih tinggi",
                "Matikan aliran listrik dan cabut steker seluruh peralatan rumah",
                "Bawa tas siaga darurat (dokumen, obat esensial, HP, powerbank)",
                "Bantu lansia, balita, dan warga berkebutuhan khusus",
                "Hubungi call center darurat BPBD 112 atau posko siaga setempat",
            ]
        elif final_probability >= 35.0:
            tier = "WASPADA"
            headline = "Waspada Banjir"
            badge = f"STATUS: {primary_station.status_tier}" if primary_station.status_tier != "NORMAL" else "STATUS: SIAGA 3"
            eta_text = "Potensi Genangan: 2 - 4 Jam"
            depth_text = "15 - 40 cm"
            is_evac = False
            checklist = [
                "Amankan perabotan dan barang elektronik ke tempat yang lebih tinggi",
                "Pindahkan kendaraan ke area parkir yang bebas dari potensi genangan",
                "Pastikan saluran air dan got di sekitar lingkungan tidak tersumbat",
                "Simpan dokumen berharga dalam wadah kedap air",
                "Pantau pembaharuan informasi TMA dan cuaca di aplikasi PRAKIRA",
            ]
        else:
            tier = "RENDAH"
            headline = "Kondisi Aman"
            badge = "STATUS: NORMAL"
            eta_text = "Aman (Aliran Sungai Terkendali)"
            depth_text = "0 cm (Tidak Ada Genangan)"
            is_evac = False
            checklist = [
                "Aktivitas warga dapat berjalan normal seperti biasa",
                "Jaga kebersihan lingkungan dengan tidak membuang sampah ke saluran air",
                "Pantau prakiraan cuaca harian secara berkala",
            ]

        summary = f"{primary_station.station_name}: {int(primary_station.water_level_cm)} cm ({primary_station.trend.title()})"

        return FloodLikelihoodResult(
            flood_probability_percent=final_probability,
            warning_tier=tier,
            status_badge=badge,
            headline=headline,
            primary_station_name=primary_station.station_name,
            primary_station_water_level_cm=primary_station.water_level_cm,
            primary_station_trend=primary_station.trend,
            summary_text=summary,
            eta_text=eta_text,
            estimated_depth_text=depth_text,
            is_evacuation_alert=is_evac,
            contributing_factors=contributing_factors,
            evacuation_checklist=checklist,
            is_flood_within_1h=is_flood_within_1h,
            prediction_1h_label=prediction_1h_label,
            prediction_1h_explanation=prediction_1h_explanation,
            flow_velocity_mps=flow_velocity_mps,
            transit_time_minutes=transit_time_minutes,
            nearest_watergate_distance_km=dist_km,
            rainfall_next_1h_mm=rainfall_next_1h_mm,
        )

    @classmethod
    def _default_safe_result(cls, area_name: str) -> FloodLikelihoodResult:
        return FloodLikelihoodResult(
            flood_probability_percent=10.0,
            warning_tier="RENDAH",
            status_badge="STATUS: NORMAL",
            headline="Kondisi Aman",
            primary_station_name="Pintu Air Terdekat",
            primary_station_water_level_cm=0.0,
            primary_station_trend="STABIL",
            summary_text="Pintu Air Terdekat: Normal (Stabil)",
            eta_text="Aman (Aliran Sungai Terkendali)",
            estimated_depth_text="0 cm",
            is_evacuation_alert=False,
            contributing_factors=["Seluruh pos pantau sungai berada di bawah batas normal."],
            evacuation_checklist=["Kondisi aman, pantau informasi cuaca secara berkala."],
            is_flood_within_1h=False,
            prediction_1h_label="✅ DIPREDIKSI AMAN DALAM 1 JAM KEDEPAN",
            prediction_1h_explanation=f"Kondisi hidrologi di {area_name} terpantau aman dan terkendali.",
            flow_velocity_mps=1.0,
            transit_time_minutes=60,
            nearest_watergate_distance_km=0.0,
            rainfall_next_1h_mm=0.0,
        )
