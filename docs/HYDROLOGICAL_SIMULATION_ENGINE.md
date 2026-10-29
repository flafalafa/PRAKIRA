# Mesin Simulasi Hidrologi (HYDROLOGICAL_SIMULATION_ENGINE)

Versi: 2.0  
Proyek: PRAKIRA  
Status: Spesifikasi Arsitektur Pengembangan  
Pemilik: Tim Arsitektur & Hidrologi  

---

## 0. Konteks & Masalah

### Masalah Inti
API real-time untuk pintu air dan telemetry sungai di wilayah Bodetabek **sangat terbatas**. DSDA Jakarta hanya mencakup stasiun dalam wilayah DKI Jakarta. Area seperti Tangerang Selatan, Bekasi, Depok, dan Bogor sering kali **tidak memiliki data sensor real-time**.

### Solusi
PRAKIRA harus memiliki **mesin perhitungan hidrologi sendiri** yang dapat:
1. Mengestimasi kondisi sungai dan drainase **tanpa bergantung pada sensor real-time**
2. Menghitung pergerakan air dari hulu ke hilir berdasarkan **fisika hidrologi**
3. Menginterpolasi data untuk area yang tidak memiliki sensor
4. Menggabungkan data parsial (cuaca saja, atau cuaca + beberapa sensor) menjadi prediksi yang bermakna

---

## 1. Arsitektur Mesin Simulasi (Simulation Engine Architecture)

Mesin ini adalah lapisan baru yang duduk di antara **Collector Layer** dan **Flood Decision Engine**.

```
┌─────────────────────────────────────────────────────────┐
│                  DATA COLLECTOR LAYER                    │
│  (BMKG, OpenWeather, DSDA, RainViewer, Open-Meteo)       │
└──────────────────────┬──────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────┐
│              ★ HYDROLOGICAL SIMULATION ENGINE ★          │
│                                                          │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────┐ │
│  │ Rainfall-   │  │ River Flow   │  │ Wind-Driven    │ │
│  │ Runoff      │→ │ Routing      │  │ Rain Tracker   │ │
│  │ Model       │  │ (Muskingum)  │  │ (Storm Vector) │ │
│  └─────────────┘  └──────────────┘  └────────────────┘ │
│         ↓                ↓                    ↓          │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────┐ │
│  │ Channel     │  │ Drainage     │  │ Spatial        │ │
│  │ Hydraulics  │  │ Capacity     │  │ Interpolation  │ │
│  │ (Manning)   │  │ Model        │  │ Engine         │ │
│  └─────────────┘  └──────────────┘  └────────────────┘ │
│         ↓                ↓                    ↓          │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────┐ │
│  │ Water Gate  │  │ DEM-Based    │  │ Historical     │ │
│  │ & Control   │  │ Flow Acc.    │  │ Pattern        │ │
│  │ Structure   │  │ Analysis     │  │ Matching       │ │
│  └─────────────┘  └──────────────┘  └────────────────┘ │
│                       ↓                                  │
│         ┌──────────────────────────┐                    │
│         │  Simulation Orchestrator │                    │
│         │  (HydroSnapshot Builder) │                    │
│         └──────────────────────────┘                    │
└──────────────────────┬──────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────┐
│              FLOOD DECISION ENGINE (FDE)                 │
│  (Rule Evaluation → Risk Score → ETA → Severity)        │
└──────────────────────┬──────────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────────┐
│              PREDICTION & NOTIFICATION                   │
└─────────────────────────────────────────────────────────┘
```

---

## 2. Modul A: Rainfall-Runoff Model (Model Limpasan Hujan)

### Tujuan
Mengubah data curah hujan menjadi estimasi **volume limpasan permukaan (surface runoff)** yang masuk ke sistem sungai.

### Metode: SCS-CN (Soil Conservation Service - Curve Number)

SCS-CN adalah metode standar internasional yang menghitung limpasan berdasarkan:
- **Curah hujan (P)** dalam mm
- **Curve Number (CN)** — indeks yang merepresentasikan karakteristik permukaan:
  - CN = 100 (permukaan kedap air, beton, aspal)
  - CN = 80 (area permukiman padat)
  - CN = 60 (area permukiman sedang)
  - CN = 40 (hutan, lahan terbuka dengan tanah porus)
- **Antecedent Moisture Condition (AMC)** — kelembaban tanah sebelumnya (3-5 hari terakhir)

### Formula
```
S = (25400 / CN) - 254          (Retensi maksimum, mm)
Ia = 0.2 × S                     (Inisial abstraksi, mm)

Jika P > Ia:
  Q = (P - Ia)² / (P - Ia + S)   (Limpasan, mm)
Jika P ≤ Ia:
  Q = 0                           (Tidak ada limpasan)
```

### Data yang Dibutuhkan
- Curah hujan akumulasi 1jam, 3jam, 6jam, 12jam, 24jam
- Peta tata guna lahan (land use) → konversi ke CN
- Curah hujan historis 5 hari sebelumnya (untuk AMC)

### Output
- **Runoff depth (mm)** — kedalaman limpasan permukaan
- **Runoff volume (m³)** — volume air yang masuk ke DAS
- **Catchment saturation index (0-1)** — seberapa jenuh tanah
- **Infiltration rate (mm/jam)** — laju serapan tanah

### Implementasi Backend
```python
# app/domain/services/hydrology/runoff_model.py

class RunoffResult(BaseModel):
    runoff_depth_mm: float
    runoff_volume_m3: float
    catchment_saturation_index: float  # 0.0 - 1.0
    infiltration_rate_mmh: float
    antecedent_moisture_condition: str  # DRY, NORMAL, WET

class RainfallRunoffModel:
    """SCS-CN based runoff calculation."""
    
    @classmethod
    def calculate(
        cls,
        rainfall_mm: float,
        curve_number: float,          # Dari land use map
        catchment_area_km2: float,
        antecedent_rainfall_5d_mm: float,  # Total curah hujan 5 hari terakhir
    ) -> RunoffResult:
        # 1. Tentukan AMC berdasarkan curah hujan 5 hari
        amc = cls._determine_amc(antecedent_rainfall_5d_mm)
        
        # 2. Adjust CN berdasarkan AMC
        adjusted_cn = cls._adjust_cn(curve_number, amc)
        
        # 3. Hitung retensi maksimum
        s = (25400.0 / adjusted_cn) - 254.0
        
        # 4. Inisial abstraksi
        ia = 0.2 * s
        
        # 5. Limpasan
        if rainfall_mm <= ia:
            runoff_depth = 0.0
        else:
            runoff_depth = ((rainfall_mm - ia) ** 2) / (rainfall_mm - ia + s)
        
        # 6. Volume limpasan
        runoff_volume = runoff_depth * catchment_area_km2 * 1000.0  # m³
        
        # 7. Saturation index
        saturation = min(1.0, antecedent_rainfall_5d_mm / 200.0)
        
        # 8. Infiltration rate (Horton model simplified)
        infiltration_rate = max(0.0, 25.0 - (saturation * 20.0))
        
        return RunoffResult(
            runoff_depth_mm=round(runoff_depth, 2),
            runoff_volume_m3=round(runoff_volume, 1),
            catchment_saturation_index=round(saturation, 3),
            infiltration_rate_mmh=round(infiltration_rate, 2),
            antecedent_moisture_condition=amc,
        )
    
    @staticmethod
    def _determine_amc(rain_5d: float) -> str:
        if rain_5d < 35.0:
            return "DRY"
        elif rain_5d > 53.0:
            return "WET"
        return "NORMAL"
    
    @staticmethod
    def _adjust_cn(cn: float, amc: str) -> float:
        if amc == "DRY":
            return cn * (4.2 - 0.054 * cn) / 10.0
        elif amc == "WET":
            return cn * (0.054 + 0.42) / 1.0 + cn * 0.054
        return cn
```

---

## 3. Modul B: River Flow Routing (Model Perutean Aliran Sungai)

### Tujuan
Menghitung **pergerakan gelombang banjir (flood wave)** dari hulu ke hilir. Menentukan **kapan** air dari titik A akan tiba di titik B, dan **berapa** volume/tinggi air saat tiba.

### Metode: Muskingum-Cunge

Muskingum-Cunge adalah metode perutean sungai berbasis fisika yang menghitung:
- **Kecepatan rambatan gelombang (celerity)** — seberapa cepat gelombang banjir merambat
- **Redaman gelombang (attenuation)** — seberapa banyak gelombang berkurang saat menjauh dari sumber

### Formula
```
Celerity (c) = (5/3) × Manning_velocity     (untuk saluran lebar)

Manning velocity (v) = (1/n) × R^(2/3) × S^(1/2)

Dimana:
  n = Manning roughness coefficient (0.025-0.060 untuk sungai alami)
  R = Hydraulic radius (m) — A/P (area basah / keliling basah)
  S = Slope kemiringan sungai (m/m)
  
Courant number: C = c × Δt / Δx
Attenuation: X = (1 - (q_ref / (2 × c × S × Δx × B))) / 2

Routing coefficients:
  C0 = (1 - C + X) / (1 + C + X)
  C1 = (C + X) / (1 + C + X)  
  C2 = (1 - C - X) / (1 + C + X)

Outflow(t+1) = C0 × Inflow(t+1) + C1 × Inflow(t) + C2 × Outflow(t)
```

### Data yang Dibutuhkan
- Geometri sungai: lebar, kedalaman, penampang silang
- Kemiringan sungai (slope) dari DEM
- Manning roughness (dari klasifikasi sungai)
- Panjang segmen sungai antara titik sumber dan target
- Inflow hydrograph (dari Rainfall-Runoff Model atau observasi hulu)

### Output
- **Flow hydrograph** di setiap titik sepanjang sungai
- **Peak flow (m³/s)** — debit puncak yang tiba di lokasi target
- **Time to peak (menit)** — waktu hingga debit puncak tiba
- **Attenuation factor (0-1)** — seberapa berkurang gelombang dari sumber
- **Flood wave celerity (m/s)** — kecepatan rambatan gelombang

### Implementasi Backend
```python
# app/domain/services/hydrology/river_routing.py

class RoutingResult(BaseModel):
    peak_flow_m3s: float
    time_to_peak_minutes: int
    attenuation_factor: float          # 0.0 - 1.0
    flood_wave_celerity_ms: float
    arrival_time_minutes: int          # ETA air tiba di lokasi
    flow_at_target_m3s: float          # Debit di titik target
    water_level_at_target_cm: float    # Estimasi TMA di target

class MuskingumCungeRouter:
    """River flow routing using Muskingum-Cunge method."""
    
    @classmethod
    def route(
        cls,
        inflow_m3s: float,              # Debit masuk di hulu
        segment_length_km: float,       # Jarak hulu-hilir
        river_width_m: float,           # Lebar sungai
        river_depth_m: float,           # Kedalaman rata-rata
        river_slope: float,             # Kemiringan (m/m)
        manning_n: float = 0.035,       # Roughness coefficient
        time_step_minutes: int = 10,    # Interval perhitungan
    ) -> RoutingResult:
        # 1. Hydraulic radius (approx rectangular channel)
        area = river_width_m * river_depth_m
        wetted_perimeter = river_width_m + 2 * river_depth_m
        r = area / wetted_perimeter
        
        # 2. Manning velocity
        v_manning = (1.0 / manning_n) * (r ** (2.0/3.0)) * (river_slope ** 0.5)
        
        # 3. Wave celerity (Kinematic wave for wide channel)
        celerity = (5.0 / 3.0) * v_manning
        
        # 4. Convert units
        dt = time_step_minutes * 60.0      # seconds
        dx = segment_length_km * 1000.0    # meters
        
        # 5. Courant number
        c_num = celerity * dt / dx
        
        # 6. Reference discharge for attenuation
        q_ref = inflow_m3s
        b = river_width_m
        
        # 7. Attenuation parameter X
        if celerity > 0 and river_slope > 0:
            x_param = max(0.0, min(0.5, 0.5 * (1 - q_ref / (2 * celerity * river_slope * dx * b))))
        else:
            x_param = 0.25  # Default
        
        # 8. Muskingum coefficients
        denom = 1 + c_num + x_param
        c0 = (1 - c_num + x_param) / denom
        c1 = (c_num + x_param) / denom
        c2 = (1 - c_num - x_param) / denom
        
        # 9. Route through segments
        dx_m = dx
        total_segments = max(1, int(dx / (celerity * dt))) if celerity > 0 else 1
        
        current_inflow = inflow_m3s
        current_outflow = inflow_m3s * 0.9  # Initial estimate
        
        for i in range(total_segments):
            new_outflow = c0 * current_inflow + c1 * current_inflow + c2 * current_outflow
            current_outflow = max(0.0, new_outflow)
        
        # 10. Attenuation
        attenuation = current_outflow / inflow_m3s if inflow_m3s > 0 else 1.0
        
        # 11. Time to peak
        travel_time_s = dx / celerity if celerity > 0 else 9999
        time_to_peak = int(travel_time_s / 60.0)
        
        # 12. Estimate water level at target (rating curve approximation)
        # Q = C × h^(5/3) × B (simplified Manning-based rating)
        if river_width_m > 0:
            c_rating = (1.0 / manning_n) * (river_slope ** 0.5)
            water_level = ((current_outflow / (c_rating * river_width_m)) ** (3.0/5.0)) * 100  # cm
        else:
            water_level = 0.0
        
        return RoutingResult(
            peak_flow_m3s=round(current_outflow, 2),
            time_to_peak_minutes=max(10, time_to_peak),
            attenuation_factor=round(attenuation, 3),
            flood_wave_celerity_ms=round(celerity, 2),
            arrival_time_minutes=max(10, time_to_peak),
            flow_at_target_m3s=round(current_outflow, 2),
            water_level_at_target_cm=round(water_level, 1),
        )
```

---

## 4. Modul C: Wind-Driven Rain Tracker (Pelacak Hujan Berbasis Angin)

### Tujuan
Memprediksi **ke mana** dan **kapan** sel hujan (rain cell) akan bergerak, berdasarkan vektor angin. Ini penting untuk memprediksi curah hujan di lokasi yang tidak memiliki stasiun cuaca sendiri.

### Metode: Storm Cell Tracking dengan Vector Extrapolation

### Perhitungan
```
1. Identifikasi sel hujan dari data radar/satelit (RainViewer/BMKG)
   - Lokasi sel (lat, lon)
   - Intensitas (dBZ → mm/jam via Z-R relationship)
   - Ukuran sel (km²)

2. Hitung vektor pergerakan dari data angin:
   Δlat = wind_speed_ms × cos(wind_direction_rad) × Δt
   Δlon = wind_speed_ms × sin(wind_direction_rad) × Δt / cos(lat_rad)

3. Z-R Relationship (Marshall-Palmer):
   R = (Z / 200)^(1/1.6)   → R = rainfall rate (mm/jam)
   Z = radar reflectivity (mm⁶/m³)
   dBZ = 10 × log10(Z)

4. Estimasi kedatangan:
   ETA = distance_to_target / storm_speed
```

### Data yang Dibutuhkan
- Kecepatan angin (m/s) — dari OpenWeather/Open-Meteo
- Arah angin (derajat) — dari OpenWeather/Open-Meteo
- Data radar reflectivity (dBZ) — dari RainViewer
- Lokasi sel hujan — dari RainViewer

### Output
- **Storm trajectory** — jalur pergerakan sel hujan (poligon lintang/bujur)
- **ETA hujan tiba di target (menit)**
- **Estimasi intensitas hujan saat tiba (mm/jam)**
- **Probabilitas hujan mencapai target (0-1)** — berdasarkan ukuran sel & jarak
- **Storm decay factor (0-1)** — seberapa berkurang intensitas saat tiba

### Implementasi Backend
```python
# app/domain/services/hydrology/storm_tracker.py

class StormTrackResult(BaseModel):
    will_reach_target: bool
    eta_minutes: int
    estimated_intensity_mmh: float
    probability: float               # 0.0 - 1.0
    decay_factor: float             # 0.0 - 1.0
    trajectory_points: List[Tuple[float, float]]  # [(lat, lon), ...]

class WindDrivenRainTracker:
    """Track storm cells using wind vectors and predict arrival."""
    
    @classmethod
    def track(
        cls,
        storm_lat: float,
        storm_lon: float,
        storm_intensity_dbz: float,    # Radar reflectivity
        storm_size_km2: float,
        wind_speed_ms: float,
        wind_direction_deg: float,     # 0=North, 90=East
        target_lat: float,
        target_lon: float,
    ) -> StormTrackResult:
        # 1. Convert dBZ to rainfall rate (Marshall-Palmer Z-R)
        z = 10 ** (storm_intensity_dbz / 10.0)
        rainfall_rate = (z / 200.0) ** (1.0 / 1.6)
        
        # 2. Calculate storm velocity vector
        wind_dir_rad = math.radians(wind_direction_deg)
        v_lat = wind_speed_ms * math.cos(wind_dir_rad)    # m/s northward
        v_lon = wind_speed_ms * math.sin(wind_dir_rad)    # m/s eastward
        
        # 3. Distance from storm to target
        distance_km = haversine_distance_km(storm_lat, storm_lon, target_lat, target_lon)
        
        # 4. Bearing from storm to target
        bearing = cls._calculate_bearing(storm_lat, storm_lon, target_lat, target_lon)
        
        # 5. Angle between wind direction and bearing
        angle_diff = abs(cls._angle_diff(wind_direction_deg, bearing))
        
        # 6. Probability of reaching target
        # Storm reaches target if angle diff < 45 degrees
        if angle_diff > 60:
            probability = 0.0
        elif angle_diff > 30:
            probability = 0.3 * (1 - (angle_diff - 30) / 30)
        else:
            probability = 1.0 - (angle_diff / 60.0)
        
        # Factor in storm size (larger storms cover more area)
        storm_radius_km = math.sqrt(storm_size_km2 / math.pi)
        coverage_factor = min(1.0, storm_radius_km / max(distance_km, 1.0))
        probability *= coverage_factor
        
        # 7. ETA
        if wind_speed_ms > 0.5 and probability > 0.1:
            travel_time_s = (distance_km * 1000.0) / wind_speed_ms
            eta_minutes = int(travel_time_s / 60.0)
        else:
            eta_minutes = 999
        
        # 8. Decay factor (storms weaken over time/distance)
        # Typical storm lifetime: 30-60 minutes
        if eta_minutes > 0:
            decay = max(0.1, 1.0 - (eta_minutes / 90.0))
        else:
            decay = 1.0
        
        # 9. Estimated intensity at arrival
        intensity_at_arrival = rainfall_rate * decay
        
        # 10. Trajectory points (every 10 minutes)
        trajectory = []
        steps = min(6, max(1, eta_minutes // 10))
        for i in range(steps + 1):
            t = i * 600  # 10 minutes in seconds
            dlat = (v_lat * t) / 111000.0  # 1 degree lat ≈ 111km
            dlon = (v_lon * t) / (111000.0 * math.cos(math.radians(storm_lat)))
            trajectory.append((storm_lat + dlat, storm_lon + dlon))
        
        will_reach = probability > 0.2 and eta_minutes < 120 and intensity_at_arrival > 0.5
        
        return StormTrackResult(
            will_reach_target=will_reach,
            eta_minutes=min(720, max(1, eta_minutes)),
            estimated_intensity_mmh=round(intensity_at_arrival, 1),
            probability=round(probability, 2),
            decay_factor=round(decay, 2),
            trajectory_points=trajectory,
        )
    
    @staticmethod
    def _calculate_bearing(lat1, lon1, lat2, lon2) -> float:
        lat1, lon1, lat2, lon2 = map(math.radians, [lat1, lon1, lat2, lon2])
        dlon = lon2 - lon1
        x = math.sin(dlon) * math.cos(lat2)
        y = math.cos(lat1) * math.sin(lat2) - math.sin(lat1) * math.cos(lat2) * math.cos(dlon)
        return (math.degrees(math.atan2(x, y)) + 360) % 360
    
    @staticmethod
    def _angle_diff(a, b) -> float:
        return min(abs(a - b), 360 - abs(a - b))
```

---

## 5. Modul D: Channel Hydraulics (Hidrolika Saluran)

### Tujuan
Menghitung **kedalaman air, kecepatan aliran, dan kondisi luapan** di setiap titik sepanjang sungai berdasarkan debit dan geometri saluran.

### Metode: Manning's Equation + Normal Depth Calculation

### Formula
```
Q = (1/n) × A × R^(2/3) × S^(1/2)     (Manning's equation)

Dimana:
  Q = Debit (m³/s)
  n = Manning roughness
  A = Area basah (m²)
  R = Radius hidrolis = A/P (m)
  P = Keliling basah (m)
  S = Kemiringan garis energi (≈ kemiringan sungai)

Untuk saluran trapesoid (bentuk sungai alami):
  A = b×y + z×y²    (b = lebar dasar, y = kedalaman, z = side slope)
  P = b + 2y×√(1+z²)
```

### Output
- **Normal depth (m)** — kedalaman air pada debit tertentu
- **Flow velocity (m/s)** — kecepatan aliran
- **Froude number** — indikator aliran subkritis/supercritikal
- **Overflow status** — apakah air meluap dari channel
- **Shear stress (Pa)** — tekanan geser pada dasar sungai (indikasi erosi)

---

## 6. Modul E: Drainage Capacity Model (Model Kapasitas Drainase)

### Tujuan
Menghitung **kapasitas sistem drainase perkotaan** dan mendeteksi kapan sistem akan kewalahan.

### Perhitungan
```
1. Kapasitas saluran drainase (Manning):
   Q_drain = (1/n) × A × R^(2/3) × S^(1/2)
   
2. Total inflow ke drainase:
   Q_inflow = (Runoff depth × Catchment area × 1000) / 3600   (m³/s)
   
3. Kapasitas pompa (jika ada):
   Q_pump = Σ pump_capacity_per_unit × active_units
   
4. Kolam retensi:
   V_retention_available = V_max - V_current
   
5. Overflow condition:
   Jika Q_inflow > (Q_drain + Q_pump) → OVERWHELMED
   Surplus = Q_inflow - (Q_drain + Q_pump) → volume yang melimpas ke permukaan
```

### Output
- **Drainage capacity (m³/s)** — kapasitas total sistem drainase
- **Current inflow (m³/s)** — air yang masuk ke sistem
- **Capacity utilization (%)** — persentase pemakaian kapasitas
- **Overflow volume (m³)** — volume yang melimpas jika kewalahan
- **Time to overwhelm (menit)** — estimasi waktu hingga sistem jebol
- **Retention pond status** — kapasitas tersisa kolam retensi

---

## 7. Modul F: Spatial Interpolation Engine (Mesin Interpolasi Spasial)

### Tujuan
**Mengisi kekosongan data** untuk area yang tidak memiliki sensor pintu air atau stasiun cuaca. Ini adalah modul kritis untuk wilayah Bodetabek di mana data sensor terbatas.

### Metode: Inverse Distance Weighting (IDW) + DEM-Based Extrapolation

### Algoritma
```
1. Kumpulkan semua observasi terdekat (stasiun cuaca, pintu air, AWS)
   dalam radius 30km dari target

2. IDW Interpolation:
   Nilai_target = Σ(wi × vi) / Σ(wi)
   
   Dimana:
   wi = 1 / di^p     (weight, p = 2 untuk power parameter)
   di = jarak ke stasiun i
   vi = nilai observasi stasiun i

3. DEM-Based Elevation Correction:
   - Jika target lebih tinggi dari stasiun terdekat → kurangi estimasi TMA
   - Jika target lebih rendah → tingkatkan estimasi TMA
   
   Δh = elevation_target - elevation_station
   Adjusted_TMA = interpolated_TMA - (Δh × factor)
   (factor = 0.5 jika target lebih tinggi, 1.2 jika lebih rendah)

4. Temporal Interpolation:
   - Jika data terbaru > 30 menit → decay factor
   - confidence = max(0, 1 - (age_minutes / 120))
```

### Output
- **Interpolated water level (cm)** — estimasi TMA di lokasi tanpa sensor
- **Interpolated rainfall (mm)** — estimasi curah hujan di lokasi
- **Data confidence (0-1)** — tingkat kepercayaan interpolasi
- **Source stations used** — daftar stasiun yang dipakai untuk interpolasi
- **Max data age (minutes)** — usia data tertua yang dipakai

### Implementasi Backend
```python
# app/domain/services/hydrology/spatial_interpolation.py

class InterpolationResult(BaseModel):
    interpolated_rainfall_mm: float
    interpolated_water_level_cm: float
    confidence: float                    # 0.0 - 1.0
    source_count: int
    max_data_age_minutes: int
    nearest_station_distance_km: float

class SpatialInterpolationEngine:
    """Interpolate environmental data for areas without sensors."""
    
    @classmethod
    def interpolate(
        cls,
        target_lat: float,
        target_lon: float,
        target_elevation_m: float,
        weather_observations: List[WeatherObs],    # Stasiun terdekat
        river_observations: List[RiverObs],         # Pintu air terdekat
    ) -> InterpolationResult:
        # 1. Interpolate rainfall using IDW
        rainfall, rain_conf, rain_age, rain_dist = cls._idw_interpolate(
            target_lat, target_lon,
            [(o.latitude, o.longitude, o.rainfall_mm) for o in weather_observations]
        )
        
        # 2. Interpolate water level using IDW + elevation correction
        raw_water_level, wl_conf, wl_age, wl_dist = cls._idw_interpolate(
            target_lat, target_lon,
            [(o.latitude, o.longitude, o.water_level_cm) for o in river_observations]
        )
        
        # 3. Elevation correction for water level
        if river_observations:
            avg_station_elev = sum(o.elevation_m for o in river_observations) / len(river_observations)
            elev_diff = target_elevation_m - avg_station_elev
            
            if elev_diff > 5:  # Target higher
                corrected_wl = raw_water_level * 0.7
            elif elev_diff < -5:  # Target lower
                corrected_wl = raw_water_level * 1.15
            else:
                corrected_wl = raw_water_level
        else:
            corrected_wl = 0.0
            wl_conf = 0.0
        
        # 4. Overall confidence
        confidence = (rain_conf * 0.4 + wl_conf * 0.6) if river_observations else (rain_conf * 0.5)
        
        # 5. Data age
        max_age = max(rain_age, wl_age) if river_observations else rain_age
        
        return InterpolationResult(
            interpolated_rainfall_mm=round(rainfall, 1),
            interpolated_water_level_cm=round(max(0, corrected_wl), 1),
            confidence=round(confidence, 2),
            source_count=len(weather_observations) + len(river_observations),
            max_data_age_minutes=max_age,
            nearest_station_distance_km=round(min(rain_dist, wl_dist), 2),
        )
    
    @staticmethod
    def _idw_interpolate(
        target_lat: float, target_lon: float,
        observations: List[Tuple[float, float, float]],  # (lat, lon, value)
        power: float = 2.0,
    ) -> Tuple[float, float, int, float]:
        if not observations:
            return 0.0, 0.0, 999, 999.0
        
        total_weight = 0.0
        total_value = 0.0
        max_age = 0
        min_dist = 999.0
        
        for lat, lon, value in observations:
            dist = haversine_distance_km(target_lat, target_lon, lat, lon)
            if dist < 0.01:
                dist = 0.01
            
            weight = 1.0 / (dist ** power)
            total_weight += weight
            total_value += weight * value
            min_dist = min(min_dist, dist)
        
        interpolated = total_value / total_weight if total_weight > 0 else 0.0
        
        # Confidence decreases with distance
        confidence = max(0.0, min(1.0, 1.0 - (min_dist / 30.0)))
        
        return interpolated, confidence, max_age, min_dist
```

---

## 8. Modul G: DEM-Based Flow Analysis (Analisis Aliran Berbasis DEM)

### Tujuan
Menggunakan **Digital Elevation Model (DEM)** untuk memprediksi ke mana air akan mengalir dan berkumpul, bahkan tanpa data sungai.

### Perhitungan
```
1. Flow Direction: D8 algorithm
   Untuk setiap piksel DEM, tentukan arah aliran ke piksel tetangga terendah.

2. Flow Accumulation:
   Hitung jumlah piksel yang mengalir ke setiap piksel.
   Area dengan akumulasi tinggi = jalur sungai alami / area genangan.

3. Depression Filling:
   Identifikasi "cekungan" (depression) di permukaan DEM.
   Cekungan = area yang akan tergenang air.

4. Slope Analysis:
   Hitung kemiringan permukaan.
   Slope < 2% = area datar, potensi genangan.
   Slope > 10% = area curam, aliran cepat.
```

### Output
- **Flow direction map** — peta arah aliran permukaan
- **Flow accumulation map** — peta area akumulasi air
- **Depression areas** — titik/area cekungan yang akan tergenang
- **Slope classification** — klasifikasi kemiringan lahan
- **Natural drainage pathways** — jalur drainase alami
- **Flood susceptibility zones** — zonasi rawan banjir berdasarkan topografi

---

## 9. Modul H: Water Gate & Control Structure Model

### Tujuan
Memodelkan **kapasitas dan operasi pintu air, pompa, dan kolam retensi** untuk menentukan kapan infrastruktur akan kewalahan.

### Perhitungan
```
1. Water Gate Capacity:
   Q_gate = Cd × b × g × H^(1/2)    (Orifice equation)
   
   Dimana:
   Cd = Coefficient of discharge (0.6-0.7)
   b = Gate width (m)
   g = Gravitational acceleration (9.81 m/s²)
   H = Head difference (m)

2. Storage Capacity:
   V_available = V_max - V_current
   
3. Time to overflow:
   t_overflow = V_available / (Q_inflow - Q_outflow)
   
4. Pump capacity:
   Q_total_pump = Σ(pump_i × status_i)
   
5. System balance:
   Net_flow = Q_inflow - Q_gate_out - Q_pump_out
   Jika Net_flow > 0 → sistem terbebani
   Jika Net_flow > V_available / Δt → OVERFLOW
```

### Output
- **Gate discharge capacity (m³/s)** — kapasitas debit pintu air
- **Available storage (m³)** — kapasitas penyimpanan tersisa
- **Time to overflow (menit)** — waktu hingga pintu air terlampaui
- **System status** — NORMAL / STRESSED / CRITICAL / OVERFLOW
- **Net flow balance (m³/s)** — selisih inflow vs outflow

---

## 10. Modul I: Historical Pattern Matching (Pencocokan Pola Historis)

### Tujuan
Mencari **kesamaan kondisi saat ini dengan kejadian banjir historis** untuk meningkatkan akurasi prediksi tanpa membutuhkan model ML yang kompleks.

### Metode: Nearest Neighbor Pattern Matching

### Algoritma
```
1. Buat feature vector dari kondisi saat ini:
   v_current = [
     rainfall_1h, rainfall_3h, rainfall_6h, rainfall_24h,
     water_level_cm, trend, capacity_usage,
     wind_speed, wind_direction,
     catchment_saturation, season
   ]

2. Cari kejadian banjir historis dengan feature vector paling mirip:
   similarity = 1 - (euclidean_distance(v_current, v_historical) / max_distance)

3. Ambil top-5 kejadian paling mirip (similarity > 0.7)

4. Hitung weighted outcome:
   flood_probability = Σ(wi × did_flood_i) / Σ(wi)
   
   Dimana wi = similarity_i dan did_flood_i = 1 jika banjir terjadi

5. Ambil ETA rata-rata dari kejadian banjir yang cocok
```

### Output
- **Pattern match score (0-1)** — seberapa mirip dengan kondisi banjir historis
- **Historical flood probability (%)** — probabilitas berdasarkan pola masa lalu
- **Matched events** — daftar kejadian banjir yang paling mirip
- **Historical ETA (menit)** — estimasi waktu berdasarkan pola historis
- **Historical depth (cm)** — estimasi kedalaman dari kejadian serupa

---

## 11. Simulation Orchestrator (Orkestrator Simulasi)

### Tujuan
Menggabungkan semua modul menjadi satu **HydroSnapshot** yang komprehensif.

### Workflow
```
1. Kumpulkan semua data tersedia (cuaca, radar, pintu air, DEM)
   ↓
2. Jalankan Spatial Interpolation (jika data sensor tidak lengkap)
   → interpolated_rainfall, interpolated_water_level
   ↓
3. Jalankan Wind-Driven Rain Tracker
   → storm_eta, estimated_rain_at_target
   ↓
4. Jalankan Rainfall-Runoff Model
   → runoff_volume, catchment_saturation
   ↓
5. Jalankan River Flow Routing
   → peak_flow, time_to_peak, water_level_at_target
   ↓
6. Jalankan Channel Hydraulics
   → normal_depth, overflow_status, flow_velocity
   ↓
7. Jalankan Drainage Capacity Model
   → drainage_capacity, overflow_volume, time_to_overwhelm
   ↓
8. Jalankan Water Gate Model
   → gate_status, time_to_overflow
   ↓
9. Jalankan Historical Pattern Matching
   → historical_probability, historical_eta
   ↓
10. Jalankan DEM-Based Flow Analysis (pre-computed)
    → flood_susceptibility_zone, depression_areas
    ↓
11. Compile HydroSnapshot
    → Semua hasil digabung menjadi satu objek
    → Confidence score dihitung dari kelengkapan data
```

### HydroSnapshot Output
```python
class HydroSnapshot(BaseModel):
    """Complete hydrological state snapshot for a target location."""
    
    # Source data quality
    data_completeness: float           # 0.0 - 1.0 (berapa banyak data tersedia)
    interpolation_used: bool           # Apakah interpolasi dipakai
    source_count: int
    
    # Rainfall
    current_rainfall_mmh: float
    forecast_rainfall_1h_mm: float
    forecast_rainfall_3h_mm: float
    storm_eta_minutes: int            # ETA storm cell arrival
    storm_probability: float
    
    # Runoff
    runoff_depth_mm: float
    runoff_volume_m3: float
    catchment_saturation: float
    infiltration_rate_mmh: float
    
    # River
    estimated_water_level_cm: float
    river_flow_velocity_ms: float
    peak_flow_m3s: float
    time_to_peak_minutes: int
    flood_wave_celerity_ms: float
    overflow_status: str              # NORMAL / RISING / CRITICAL / OVERFLOW
    
    # Drainage
    drainage_capacity_utilization: float
    drainage_overflow_volume_m3: float
    time_to_drainage_overwhelm_minutes: int
    
    # Water Gate
    gate_status: str                  # NORMAL / STRESSED / CRITICAL / OVERFLOW
    gate_time_to_overflow_minutes: int
    
    # Terrain
    elevation_m: float
    slope_percent: float
    flood_susceptibility: str         # LOW / MEDIUM / HIGH / VERY_HIGH
    
    # Historical
    historical_match_score: float
    historical_flood_probability: float
    historical_eta_minutes: int
    
    # Overall
    composite_probability: float      # 0-100, digabung dari semua modul
    confidence_score: float           # 0-100, berdasarkan kelengkapan data
    explainability_factors: List[str] # Penjelasan untuk user
```

---

## 12. Integrasi dengan Flood Decision Engine (FDE)

HydroSnapshot menjadi **input utama** untuk Flood Decision Engine, menggantikan input mentah yang saat ini dipakai.

### Perubahan pada Risk Scoring (scoring.py)

Sebelumnya:
```python
weather_score = min(100, rainfall_intensity * 5)
hydrology_score = min(100, river_capacity_usage)
radar_score = 100 if storm_eta <= 30 else 0
historical_score = susceptibility
```

Sesudah (dengan HydroSnapshot):
```python
# Weighted multi-factor scoring dengan data fisik
weights = {
    "runoff": 0.20,        # Volume limpasan permukaan
    "river_routing": 0.25,  # Debit & ETA gelombang banjir
    "drainage": 0.15,       # Kapasitas drainase
    "storm_track": 0.15,    # Pergerakan sel hujan
    "water_gate": 0.10,     # Status pintu air
    "terrain": 0.05,        # Susceptibility topografi
    "historical": 0.10,     # Pattern matching
}

# Runoff score (0-100)
runoff_score = min(100, (snapshot.runoff_depth_mm / 50.0) * 100)

# River routing score
if snapshot.overflow_status == "OVERFLOW":
    river_score = 90
elif snapshot.overflow_status == "CRITICAL":
    river_score = 70
elif snapshot.overflow_status == "RISING":
    river_score = 45
else:
    river_score = min(30, (snapshot.estimated_water_level_cm / snapshot.danger_level_cm) * 30)

# Drainage score
drainage_score = min(100, snapshot.drainage_capacity_utilization * 100)

# Storm track score
if snapshot.storm_probability > 0.7 and snapshot.storm_eta_minutes < 60:
    storm_score = 80
elif snapshot.storm_probability > 0.4:
    storm_score = 40
else:
    storm_score = 0

# Water gate score
gate_scores = {"OVERFLOW": 95, "CRITICAL": 70, "STRESSED": 40, "NORMAL": 10}
gate_score = gate_scores.get(snapshot.gate_status, 10)

# Terrain score
terrain_scores = {"VERY_HIGH": 80, "HIGH": 60, "MEDIUM": 30, "LOW": 10}
terrain_score = terrain_scores.get(snapshot.flood_susceptibility, 10)

# Historical score
historical_score = snapshot.historical_flood_probability

# Composite
composite = sum(score * weight for score, weight in zip(
    [runoff_score, river_score, drainage_score, storm_score, gate_score, terrain_score, historical_score],
    weights.values()
))
```

---

## 13. Strategi Data untuk Area tanpa Sensor (Bodetabek)

### Problem Map
| Area | Pintu Air Real-time | Stasiun Cuaca | Radar Coverage |
|------|---------------------|---------------|----------------|
| Jakarta | DSDA (lengkap) | BMKG (lengkap) | BMKG Cengkareng |
| Tangerang Selatan | TIDAK ADA | BMKG (terbatas) | BMKG Cengkareng |
| Bekasi | TIDAK ADA | BMKG (terbatas) | BMKG Cengkareng |
| Depok | TIDAK ADA (kecuali Depok Hulu) | BMKG (terbatas) | BMKG Cengkareng |
| Bogor | TIDAK ADA | BMKG (terbatas) | BMKG Cengkareng |

### Strategy: Tiered Data Confidence

```
Tier 1: Full Data (Jakarta)
  → DSDA pintu air + BMKG cuaca + RainViewer radar
  → Confidence: 85-95%
  → Gunakan semua modul simulasi + data real-time

Tier 2: Partial Data (Tangerang Selatan, Bekasi, Depok)
  → Open-Meteo cuaca + RainViewer radar + Interpolasi pintu air
  → Confidence: 60-75%
  → Gunakan modul simulasi + spatial interpolation
  → Storm tracker menjadi sangat penting

Tier 3: Weather Only (Bogor, area terpencil)
  → Open-Meteo/OpenWeather cuaca + RainViewer radar
  → Confidence: 40-55%
  → Utamakan Rainfall-Runoff Model + DEM Analysis
  → Historical Pattern Matching menjadi kritis
  → Tandai dengan "Prediksi berdasarkan model, bukan sensor"
```

### Strategy: Multi-Source Redundancy
```
Cuaca:     Open-Meteo → OpenWeather → BMKG → WeatherAPI
Radar:     RainViewer → BMKG Radar → Satelit Himawari
Pintu Air: DSDA → BPBD lokal → Interpolasi spasial → Estimasi dari runoff
Topografi: DEMNAS (8m) → SRTM (30m) → ASTER GDEM (30m)
```

---

## 14. Database Schema Tambahan

### Tabel: hydrological_snapshots
```sql
CREATE TABLE hydrological_snapshots (
    id UUID PRIMARY KEY,
    area_id UUID NOT NULL REFERENCES areas(id),
    snapshot_time TIMESTAMP NOT NULL DEFAULT NOW(),
    
    -- Data quality
    data_completeness FLOAT NOT NULL,
    interpolation_used BOOLEAN DEFAULT FALSE,
    source_count INT,
    
    -- Rainfall
    current_rainfall_mmh FLOAT,
    forecast_rainfall_1h_mm FLOAT,
    storm_eta_minutes INT,
    storm_probability FLOAT,
    
    -- Runoff
    runoff_depth_mm FLOAT,
    runoff_volume_m3 FLOAT,
    catchment_saturation FLOAT,
    
    -- River
    estimated_water_level_cm FLOAT,
    river_flow_velocity_ms FLOAT,
    peak_flow_m3s FLOAT,
    time_to_peak_minutes INT,
    overflow_status VARCHAR(20),
    
    -- Drainage
    drainage_capacity_utilization FLOAT,
    time_to_drainage_overwhelm_minutes INT,
    
    -- Water Gate
    gate_status VARCHAR(20),
    gate_time_to_overflow_minutes INT,
    
    -- Terrain
    elevation_m FLOAT,
    slope_percent FLOAT,
    flood_susceptibility VARCHAR(20),
    
    -- Historical
    historical_match_score FLOAT,
    historical_flood_probability FLOAT,
    
    -- Overall
    composite_probability FLOAT,
    confidence_score FLOAT,
    explainability_factors JSONB,
    
    INDEX idx_snapshots_area_time (area_id, snapshot_time DESC)
);
```

### Tabel: river_segments
```sql
CREATE TABLE river_segments (
    id UUID PRIMARY KEY,
    river_id UUID NOT NULL REFERENCES rivers(id),
    segment_order INT NOT NULL,
    
    upstream_lat FLOAT, upstream_lon FLOAT,
    downstream_lat FLOAT, downstream_lon FLOAT,
    segment_length_km FLOAT,
    river_width_m FLOAT,
    river_depth_m FLOAT,
    river_slope FLOAT,
    manning_roughness FLOAT,
    danger_level_cm FLOAT,
    overflow_level_cm FLOAT,
    
    spatial GEOMETRY(LineString, 4326)
);
```

### Tabel: drainage_infrastructure
```sql
CREATE TABLE drainage_infrastructure (
    id UUID PRIMARY KEY,
    area_id UUID REFERENCES areas(id),
    type VARCHAR(20),  -- CHANNEL, PUMP, RETENTION_POND, GATE
    name VARCHAR(200),
    capacity_m3s FLOAT,
    current_utilization FLOAT,
    status VARCHAR(20),
    latitude FLOAT, longitude FLOAT,
    elevation_m FLOAT
);
```

### Tabel: watershed_profiles
```sql
CREATE TABLE watershed_profiles (
    id UUID PRIMARY KEY,
    area_id UUID REFERENCES areas(id),
    watershed_name VARCHAR(200),
    catchment_area_km2 FLOAT,
    avg_curve_number FLOAT,
    avg_slope FLOAT,
    land_use_classification JSONB,
    flow_direction JSONB,     -- Pre-computed flow direction grid
    flow_accumulation JSONB,  -- Pre-computed accumulation
    depression_areas JSONB,   -- Pre-computed flood zones
    flood_susceptibility_map JSONB
);
```

---

## 15. Pre-Computation Strategy

Beberapa perhitungan bersifat **statis** (tidak berubah setiap menit) dan harus di-pre-compute:

| Data | Frequency | Storage |
|------|-----------|---------|
| DEM → Flow Direction | Sekali (saat setup area) | watershed_profiles.flow_direction |
| DEM → Flow Accumulation | Sekali | watershed_profiles.flow_accumulation |
| DEM → Depression Areas | Sekali | watershed_profiles.depression_areas |
| DEM → Flood Susceptibility | Sekali | watershed_profiles.flood_susceptibility_map |
| Land Use → Curve Number | Tahunan | watershed_profiles.avg_curve_number |
| River Geometry | Saat setup | river_segments |
| Drainage Infrastructure | Saat setup + update manual | drainage_infrastructure |

Perhitungan **dinamis** (setiap 5-10 menit):
- Rainfall-Runoff (perlu curah hujan terbaru)
- River Flow Routing (perlu inflow terbaru)
- Storm Tracking (perlu radar terbaru)
- Spatial Interpolation (peru data sensor terbaru)
- Historical Pattern Matching (peru kondisi terbaru)
- Drainage Capacity (perlu inflow terbaru)

---

## 16. Roadmap Implementasi

### Fase 2A: Core Simulation Engine (Prioritas Tinggi)
1. ✅ Spatial Interpolation Engine — untuk area tanpa sensor
2. ✅ Wind-Driven Rain Tracker — prediksi pergerakan hujan
3. ✅ Rainfall-Runoff Model — konversi hujan ke limpasan
4. ✅ River Flow Routing — perhitungan ETA berbasis fisika

### Fase 2B: Infrastructure Model
5. Channel Hydraulics — kedalaman & kecepatan aliran
6. Drainage Capacity Model — kapasitas drainase
7. Water Gate Model — status pintu air

### Fase 2C: Advanced
8. DEM-Based Flow Analysis — analisis topografi
9. Historical Pattern Matching — ML-lite prediction
10. Simulation Orchestrator — integrasi semua modul

### Fase 3: Machine Learning Enhancement
11. Ganti Rule-Based dengan ML di modul-modul yang sudah punya data cukup
12. Continuous learning dari feedback aktual

---

## 17. Kriteria Penerimaan (Acceptance Criteria)

1. **Untuk area tanpa sensor pintu air** (Tier 2/3), sistem masih dapat menghasilkan prediksi dengan confidence ≥ 50%
2. **ETA banjir** dihitung berdasarkan perhitungan fisika (flow routing), bukan asumsi statis
3. **Storm tracking** dapat memprediksi kedatangan sel hujan dalam ±15 menit akurasi
4. **Runoff calculation** menggunakan SCS-CN dengan parameter yang dapat dikalibrasi per area
5. **Explainability**: setiap prediksi menjelaskan modul mana yang berkontribusi dan dengan data apa
6. **Confidence score** mencerminkan kelengkapan data (Tier 1 > Tier 2 > Tier 3)
7. **Sistem dapat berfungsi** bahkan jika hanya data cuaca yang tersedia (worst case)
