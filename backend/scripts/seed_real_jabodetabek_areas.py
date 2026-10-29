"""Seed real Jabodetabek flood-prone areas into PRAKIRA database."""
import asyncio
from datetime import datetime, timezone
from sqlalchemy import text
from app.persistence.engine import engine_manager

REAL_AREAS = [
    {
        "id": "area-1",
        "code": "JKT-PST",
        "name": "Jakarta Pusat",
        "province": "DKI Jakarta",
        "city": "Kota Administrasi Jakarta Pusat",
        "district": "Gambir",
        "village": "Kebon Kelapa",
        "postal_code": "10120",
        "latitude": -6.1754,
        "longitude": 106.8272,
        "elevation": 8.0,
        "area_size": 48.13,
        "status": "ACTIVE",
    },
    {
        "id": "area-2",
        "code": "JKT-SLT",
        "name": "Jakarta Selatan",
        "province": "DKI Jakarta",
        "city": "Kota Administrasi Jakarta Selatan",
        "district": "Kebayoran Baru",
        "village": "Melawai",
        "postal_code": "12160",
        "latitude": -6.2615,
        "longitude": 106.8106,
        "elevation": 26.0,
        "area_size": 141.27,
        "status": "ACTIVE",
    },
    {
        "id": "area-kp-melayu",
        "code": "JKT-KPM",
        "name": "Kampung Melayu",
        "province": "DKI Jakarta",
        "city": "Jakarta Timur",
        "district": "Jatinegara",
        "village": "Kampung Melayu",
        "postal_code": "13320",
        "latitude": -6.2248,
        "longitude": 106.8631,
        "elevation": 12.0,
        "area_size": 1.25,
        "status": "ACTIVE",
    },
    {
        "id": "area-bukit-duri",
        "code": "JKT-BKD",
        "name": "Bukit Duri",
        "province": "DKI Jakarta",
        "city": "Jakarta Selatan",
        "district": "Tebet",
        "village": "Bukit Duri",
        "postal_code": "12840",
        "latitude": -6.2201,
        "longitude": 106.8584,
        "elevation": 11.5,
        "area_size": 1.08,
        "status": "ACTIVE",
    },
    {
        "id": "area-cawang",
        "code": "JKT-CWG",
        "name": "Cawang",
        "province": "DKI Jakarta",
        "city": "Jakarta Timur",
        "district": "Kramat Jati",
        "village": "Cawang",
        "postal_code": "13630",
        "latitude": -6.2482,
        "longitude": 106.8711,
        "elevation": 14.0,
        "area_size": 1.79,
        "status": "ACTIVE",
    },
    {
        "id": "area-pluit",
        "code": "JKT-PLT",
        "name": "Pluit & Muara Baru",
        "province": "DKI Jakarta",
        "city": "Jakarta Utara",
        "district": "Penjaringan",
        "village": "Pluit",
        "postal_code": "14450",
        "latitude": -6.1184,
        "longitude": 106.7923,
        "elevation": 1.5,
        "area_size": 7.71,
        "status": "ACTIVE",
    },
    {
        "id": "area-kemang",
        "code": "JKT-KMG",
        "name": "Kemang & Bangka",
        "province": "DKI Jakarta",
        "city": "Jakarta Selatan",
        "district": "Mampang Prapatan",
        "village": "Bangka",
        "postal_code": "12730",
        "latitude": -6.2625,
        "longitude": 106.8155,
        "elevation": 22.0,
        "area_size": 3.31,
        "status": "ACTIVE",
    },
    {
        "id": "area-cengkareng",
        "code": "JKT-CKR",
        "name": "Cengkareng Barat",
        "province": "DKI Jakarta",
        "city": "Jakarta Barat",
        "district": "Cengkareng",
        "village": "Cengkareng Barat",
        "postal_code": "11730",
        "latitude": -6.1528,
        "longitude": 106.7335,
        "elevation": 5.0,
        "area_size": 4.26,
        "status": "ACTIVE",
    },
    {
        "id": "area-kelapa-gading",
        "code": "JKT-KLG",
        "name": "Kelapa Gading Barat",
        "province": "DKI Jakarta",
        "city": "Jakarta Utara",
        "district": "Kelapa Gading",
        "village": "Kelapa Gading Barat",
        "postal_code": "14240",
        "latitude": -6.1554,
        "longitude": 106.8998,
        "elevation": 4.0,
        "area_size": 5.02,
        "status": "ACTIVE",
    },
    {
        "id": "area-cipinang-melayu",
        "code": "JKT-CPM",
        "name": "Cipinang Melayu",
        "province": "DKI Jakarta",
        "city": "Jakarta Timur",
        "district": "Makasar",
        "village": "Cipinang Melayu",
        "postal_code": "13620",
        "latitude": -6.2458,
        "longitude": 106.9075,
        "elevation": 13.0,
        "area_size": 2.44,
        "status": "ACTIVE",
    },
    {
        "id": "area-rawajati",
        "code": "JKT-RWJ",
        "name": "Rawajati",
        "province": "DKI Jakarta",
        "city": "Jakarta Selatan",
        "district": "Pancoran",
        "village": "Rawajati",
        "postal_code": "12750",
        "latitude": -6.2575,
        "longitude": 106.8572,
        "elevation": 16.0,
        "area_size": 0.78,
        "status": "ACTIVE",
    },
    {
        "id": "area-depok",
        "code": "DPK-CLW",
        "name": "Bantaran Ciliwung Depok",
        "province": "Jawa Barat",
        "city": "Kota Depok",
        "district": "Pancoran Mas",
        "village": "Depok",
        "postal_code": "16431",
        "latitude": -6.4025,
        "longitude": 106.8342,
        "elevation": 72.0,
        "area_size": 8.5,
        "status": "ACTIVE",
    },
    {
        "id": "area-bekasi",
        "code": "BKS-TLK",
        "name": "Teluk Pucung (Kali Bekasi)",
        "province": "Jawa Barat",
        "city": "Kota Bekasi",
        "district": "Bekasi Utara",
        "village": "Teluk Pucung",
        "postal_code": "17121",
        "latitude": -6.2167,
        "longitude": 107.0028,
        "elevation": 18.0,
        "area_size": 5.2,
        "status": "ACTIVE",
    },
    {
        "id": "area-tangerang",
        "code": "TNG-PRK",
        "name": "Periuk (Kali Sabi)",
        "province": "Banten",
        "city": "Kota Tangerang",
        "district": "Periuk",
        "village": "Periuk Jaya",
        "postal_code": "15131",
        "latitude": -6.1842,
        "longitude": 106.5925,
        "elevation": 10.0,
        "area_size": 4.8,
        "status": "ACTIVE",
    },
    {
        "id": "area-pondok-kacang-prima",
        "code": "TGS-PKP",
        "name": "Pondok Kacang Prima (Tangsel)",
        "province": "Banten",
        "city": "Kota Tangerang Selatan",
        "district": "Pondok Aren",
        "village": "Pondok Kacang Timur",
        "postal_code": "15226",
        "latitude": -6.2564,
        "longitude": 106.6971,
        "elevation": 18.0,
        "area_size": 2.1,
        "status": "ACTIVE",
    },
]

async def seed():
    engine = engine_manager.get_engine()
    now = datetime.now(timezone.utc)
    
    async with engine.begin() as conn:
        # Archive test areas so they don't pollute the UI
        await conn.execute(text("UPDATE areas SET status = 'ARCHIVED' WHERE code LIKE 'TEST%'"))
        
        for a in REAL_AREAS:
            # Check if exists
            res = await conn.execute(text("SELECT id FROM areas WHERE id = :id OR code = :code"), {"id": a["id"], "code": a["code"]})
            existing = res.fetchone()
            
            if existing:
                await conn.execute(
                    text("""
                        UPDATE areas SET
                            name = :name,
                            province = :province,
                            city = :city,
                            district = :district,
                            village = :village,
                            postal_code = :postal_code,
                            latitude = :latitude,
                            longitude = :longitude,
                            elevation = :elevation,
                            area_size = :area_size,
                            status = :status,
                            updated_at = :updated_at
                        WHERE id = :id OR code = :code
                    """),
                    {**a, "updated_at": now}
                )
                print(f"Updated: {a['name']}")
            else:
                await conn.execute(
                    text("""
                        INSERT INTO areas (
                            id, code, name, province, city, district, village, postal_code,
                            latitude, longitude, elevation, area_size, timezone, status,
                            created_at, updated_at
                        ) VALUES (
                            :id, :code, :name, :province, :city, :district, :village, :postal_code,
                            :latitude, :longitude, :elevation, :area_size, 'Asia/Jakarta', :status,
                            :created_at, :updated_at
                        )
                    """),
                    {**a, "created_at": now, "updated_at": now}
                )
                print(f"Inserted: {a['name']}")

    print("✅ All real Jabodetabek areas successfully seeded!")
    await engine_manager.dispose()

if __name__ == "__main__":
    asyncio.run(seed())
