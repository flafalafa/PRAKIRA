# Rencana Uji Lapangan Jabodetabek: Fitur Laporan Air Warga (R-12)

Dokumen ini memandu pengujian lapangan terarah di wilayah Jabodetabek sebelum feature flag `citizen_reports_enabled` diaktifkan secara luas.

## 1. Pra-Syarat Aktivasi Terbatas (Pilot Area)
1. **Pastikan semua flag default `false`** pada lingkungan produksi sebelum pilot dimulai.
2. **Aktifkan hanya untuk area pilot** (mis. Pondok Kacang Prima `area-pkp`) melalui endpoint admin:
   - `PUT /api/v1/admin/flags/citizen_reports_enabled` dengan `scope_area_id` pilot dan `enabled: true`.
   - Aktifkan `citizen_report_photos` hanya bila storage WebP (`/data/report_photos`) sudah ter-mount dan terpantau kapasitasnya.
3. **Verifikasi Isolasi Sirine**:
   - Pastikan log scheduler tidak memicu FCM darurat maupun sirine ketika `engine_tier == RENDAH` meskipun `effective_tier` naik menjadi `WASPADA`.

## 2. Skenario Uji Lapangan (6 Kasus Wajib)
| ID | Lokasi / Kondisi | Langkah Uji | Kriteria Lulus |
|---|---|---|---|
| **FT-01 Geofence** | Titik dalam Jabodetabek (Tangsel `-6.25, 106.68`) vs luar batas (Bandung `-6.92, 107.62`) | Kirim laporan dari kedua koordinat | Jabodetabek `201 Created`; luar batas ditolak `422` |
| **FT-02 Kecepatan & Idempoten** | Pondok Kacang / Kemang / Kampung Melayu | Buka `Laporkan Air Sekarang`, pilih level+tren+titik, kirim (`<= 20 dtk`); ulangi request dengan `client_report_id` sama | Terkirim `<= 20 dtk`; retry mengembalikan `200 OK` tanpa duplikat |
| **FT-03 Privasi Peta** | Perangkat ke-2 di radius `1 km` | Panggil `GET /api/v1/reports/nearby` & lihat marker di peta | Koordinat marker memakai `location_public` (pembulatan ~150 m), bukan koordinat persis |
| **FT-04 Korroborasi & A3.6** | 3 penguji berdekatan (`< 300 m`, level sama/selisih 1) | Kirim laporan / klik `Masih Ada` dari 2 akun berbeda | Status berubah `pending -> corroborated`; `effective_tier` naik maks `+1`; sirine tidak berbunyi |
| **FT-05 Antrean Offline** | Aktifkan mode pesawat di ponsel | Kirim laporan saat offline -> tunggu 30 dtk -> nyalakan data seluler -> buka peta | Tersimpan di antrean offline dan otomatis terkirim saat online tanpa duplikasi |
| **FT-06 Sanitasi Foto** | Unggah foto JPEG ber-EXIF GPS (`citizen_report_photos = true`) | Pilih foto -> kirim -> unduh via `GET /api/v1/admin/reports/{id}/photo` | Client menghapus `APP1/COM`; server mengonversi ke WebP tanpa tag EXIF |

## 3. Kriteria Rollback Cepat (Kill Switch)
Segera matikan `citizen_reports_enabled` (`enabled: false`) apabila terjadi:
- Error `5xx` pada `/reports/*` melebihi `2%` dalam 10 menit.
- Ketidaksesuaian isolasi `engine_tier` vs `effective_tier` pada log alert/notifikasi.
- Lonjakan spam tidak terbendung oleh *rate limit* (`6 laporan/jam/user`) dan *auto-hide* (`3 flag`).
