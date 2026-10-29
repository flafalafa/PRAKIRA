# Desain Pengalaman Pengguna (UX_FLOW_V2)

Versi: 2.0  
Proyek: PRAKIRA  
Status: Spesifikasi UX  

---

## 0. Filosofi Desain

### Prinsip Utama: "Satu Pertanyaan, Satu Jawaban"
Pengguna membuka aplikasi untuk menjawab **satu pertanyaan**: *"Apakah rumah saya akan kebanjiran?"*

Semua UI harus melayani pertanyaan ini. Informasi pendukung adalah **opsional**, tidak wajib.

### Aturan Teks Minimum
- **Headline maksimal 5 kata**
- **Body text maksimal 2 baris**
- **Gunakan angka dan ikon, bukan kalimat**
- **Detail teknis disembunyikan di expandable section**

---

## 1. Alur Pengguna (User Flow) — Step-Based

### Flow Utama: "Cek Banjir"

```
┌─────────────────────────────────────────────────────┐
│ STEP 1: PILIH LOKASI                                │
│                                                      │
│  [Ikon GPS]  atau  [Pilih Wilayah ▼]               │
│                                                      │
│  → Tap untuk pilih daerah dari list                 │
│  → Atau tap GPS untuk deteksi otomatis              │
└──────────────────────┬──────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────┐
│ STEP 2: LIHAT STATUS                                │
│                                                      │
│  ┌─────────────────────────────────────┐            │
│  │  [IKON STATUS BESAR]                │            │
│  │                                     │            │
│  │  AMAN / WASPADA / BAHAYA            │            │
│  │  Peluang: 25%                       │            │
│  │                                     │            │
│  │  ETA: 2 jam  •  Kedalaman: 0-20cm   │            │
│  └─────────────────────────────────────┘            │
│                                                      │
│  → Warna card merepresentasikan status              │
│  → Tap card untuk detail                            │
└──────────────────────┬──────────────────────────────┘
                       ▼
┌─────────────────────────────────────────────────────┐
│ STEP 3: DETAIL (Opsional — Expandable)              │
│                                                      │
│  ▼ Mengapa prediksi ini?                            │
│    [Ikon hujan] Hujan 40mm/jam                      │
│    [Ikon sungai] Sungai naik 850cm                  │
│    [Ikon angin] Badai menuju lokasi                 │
│                                                      │
│  ▼ Data Telemetri                                    │
│    [Debit air] [Waktu transit] [Hujan 1 jam]        │
│                                                      │
│  ▼ Panduan Tindakan                                  │
│    [Checklist ikon-based]                            │
└─────────────────────────────────────────────────────┘
```

### Prinsip Hierarki Informasi

```
TIER 1 (Selalu Tampak):
  - Status (AMAN/WASPADA/BAHAYA)
  - Persentase peluang
  - ETA (jika berisiko)
  - Nama lokasi

TIER 2 (Tap untuk Buka):
  - Kedalaman estimasi
  - Prediksi 1 jam
  - Faktor penyebab (3 bullet points max)

TIER 3 (Scroll ke Bawah):
  - Grafik ketinggian air
  - Prakiraan cuaca per jam
  - Panduan evakuasi
  - Data pintu air
```

---

## 2. Status Card Design — Referensi Visual

### Struktur Card Status Utama (Hero Card)

```
╔══════════════════════════════════════════════════════════╗
║  [GRADIENT WARNA SESUAI STATUS]                          ║
║                                                          ║
║  ┌──┐  RISIKO BANJIR [RENDAH/SEDANG/TINGGI]   [25%]    ║
║  │🛡│  Headline (2-3 kata)                               ║
║  └──┘                                                    ║
║                                                          ║
║  [📡] Pintu Air: Manggarai • 820cm • Naik               ║
║                                                          ║
║  ┌──────────────────────────────────────────────────┐   ║
║  │ [🛡] PREDIKSI 1 JAM                              │   ║
║  │     Aman / Waspada / Bahaya                      │   ║
║  └──────────────────────────────────────────────────┘   ║
║                                                          ║
║  [🌊] Debit    │  [⏱] Transit   │  [🌧] Hujan 1h       ║
║  1,5 m³/dtk    │  ~45 mnt       │  0,0 mm               ║
║                                                          ║
║  Narasi singkat (1 kalimat)                             ║
║                                                          ║
║  [📋 Lihat panduan evakuasi                        → ]   ║
╚══════════════════════════════════════════════════════════╝
```

### Warna Status (Pertahankan yang Ada)

| Status | Gradient | Icon Circle BG | Icon Color | Icon |
|--------|----------|----------------|------------|------|
| AMAN/RENDAH | `#007953 → #006745` (Hijau) | `#D1FAE5` | `#007953` | `verified_user` |
| WASPADA | `#EA580C → #C2410C` (Oranye) | `#FFEDD5` | `#C2410C` | `warning` |
| BAHAYA | `#DC2626 → #B91C1C` (Merah) | `#FEE2E2` | `#DC2626` | `warning_amber` |

### Catatan Design
- Card menggunakan **gradient** sesuai status (sudah ada)
- Sudut melengkung 24px (sudah ada)
- Bayangan dengan warna gradient + opacity 35% (sudah ada)
- Font: SF Pro / Inter (iOS style — sudah diupdate)
- **Hindari teks panjang** — ganti dengan ikon + angka
- **Prediksi 1 jam** dalam white box terpisah (sudah ada)

---

## 3. Step-Based Detail Interaction

### Detail yang Bisa Di-Expand (Collapse/Expand)

Daripada menampilkan semua teks sekaligus, gunakan **expandable sections**:

```
┌──────────────────────────────────────────────────┐
│  ▼ Mengapa prediksi ini?                    [tap] │
│──────────────────────────────────────────────────│
│  [🌧️] Curah hujan: 40mm/jam (lebat)              │
│  [🌊] Sungai Angke: 850cm, NAIK                   │
│  [💨] Angin: 15 m/s, dari Barat Daya              │
│  [🏔️] Elevasi: 12m (rendah)                      │
└──────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────┐
│  ▶ Data Pintu Air                           [tap] │
│  (Collapsed — buka untuk lihat grafik)            │
└──────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────┐
│  ▶ Prakiraan Cuaca                          [tap] │
│  (Collapsed — buka untuk lihat timeline)          │
└──────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────┐
│  ▶ Panduan Tindakan                         [tap] │
│  (Collapsed — buka untuk lihat checklist)         │
└──────────────────────────────────────────────────┘
```

### Keuntungan Step-Based
1. **Loading cepat** — hanya Hero Card yang perlu render pertama
2. **Teks minimum** — pengguna lihat yang penting dulu
3. **On-demand detail** — pengguna kontrol informasi yang mau lihat
4. **Scroll minimum** — vertical scroll berkurang drastis

---

## 4. Screen Layout — Dashboard Baru

```
┌─────────────────────────────────────────┐
│ [Header: PRAKIRA + Logo]                │  ← Minimal header
├─────────────────────────────────────────┤
│                                         │
│ [Location Bar]                          │  ← Step 1: Pilih lokasi
│  📍 Bintaro  •  [GPS]                   │
│                                         │
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │                                     │ │
│ │     ★ HERO STATUS CARD ★            │ │  ← Step 2: Status
│ │     (Gradient, besar, menonjol)     │ │
│ │                                     │ │
│ └─────────────────────────────────────┘ │
│                                         │
├─────────────────────────────────────────┤
│                                         │
│ ▶ Mengapa prediksi ini?           [↓]   │  ← Step 3: Detail (collapsed)
│                                         │
│ ▶ Grafik Ketinggian Air           [↓]   │
│                                         │
│ ▶ Prakiraan Cuaca                 [↓]   │
│                                         │
│ ▶ Panduan Tindakan                [↓]   │
│                                         │
├─────────────────────────────────────────┤
│ [Area Carousel — scroll horizontal]     │  ← Switch area
│ [Bintaro] [Pondok Aren] [Ciputat] ...   │
└─────────────────────────────────────────┘
```

---

## 5. Panduan Implementasi Flutter

### Expandable Section Widget

```dart
// Gunakan ExpansionTile atau custom expandable widget
// untuk menggantikan semua card yang saat ini tampil sekaligus

class ExpandableInfoSection extends StatefulWidget {
  final String title;
  final IconData icon;
  final Widget child;
  final bool initiallyExpanded;

  // ...
}

// Dashboard screen hanya menampilkan:
// 1. LocationBar
// 2. HeroFloodCard (selalu tampil)
// 3. ExpandableInfoSection × N (collapsed by default)
// 4. AreaCarousel
```

### Perubahan dari Layout Saat Ini

**Saat ini (semua tampil sekaligus):**
1. LocationBar
2. HeroFloodCard
3. WeatherCard (selalu tampil)
4. WaterLevelChartCard (selalu tampil)
5. HourlyForecastCard (selalu tampil)
6. AreaCarousel

**Usulan (step-based, expandable):**
1. LocationBar
2. HeroFloodCard (selalu tampil — ini jawaban utama)
3. ExpandableSection: "Mengapa?" (faktor + telemetri)
4. ExpandableSection: "Grafik Air" (water level chart)
5. ExpandableSection: "Cuaca" (weather + hourly forecast)
6. ExpandableSection: "Panduan" (evacuation checklist)
7. AreaCarousel

---

## 6. Animasi & Transisi (Apple-style)

### Interaksi yang Terasa "Apple-like"
- **Spring animation** saat expand/collapse (bukan linear)
- **Haptic feedback** saat status berubah ke BAHAYA
- **Smooth gradient transition** saat status berubah
- **Card press scale** — card mengecil sedikit saat ditekan (0.98 scale)
- **Page transition** — slide horizontal (like iOS push)

### Flutter Implementation
```dart
// Expand dengan spring curve
AnimatedSize(
  duration: const Duration(milliseconds: 350),
  curve: Curves.fastEaseInToSlowEaseOut,
  child: _isExpanded ? content : const SizedBox.shrink(),
)

// Card press scale
GestureDetector(
  onTapDown: (_) => _scaleController.forward(),
  onTapUp: (_) => _scaleController.reverse(),
  child: ScaleTransition(
    scale: _scaleAnimation,
    child: card,
  ),
)
```

---

## 7. Dark Mode

### Apple-style Dark Mode
- Background: `#000000` (pure black untuk OLED) atau `#1C1C1E` (Apple dark)
- Card surface: `#1C1C1E` (secondary system background)
- Hero card gradient: tetap pertahankan warna status, tapi sedikit gelapkan
- Text: `#FFFFFF` primary, `#8E8E93` secondary

---

## 8. Accessibility

- Minimum tap target: 44×44pt (Apple HIG)
- Font size respects Dynamic Type
- Contrast ratio ≥ 4.5:1 untuk text
- Status communicated via color + icon + text (not color alone)
- Screen reader labels untuk semua ikon
