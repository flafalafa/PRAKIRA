"""Web Mercator tile mathematics for zoom-7 Jabodetabek radar mosaic (Bagian II.5)."""
from __future__ import annotations

import math
from typing import List, Tuple

TILE_SIZE = 256
RADAR_ZOOM = 7

# Jabodetabek bounding box (matches Lampiran A2 & Bagian II.5)
JABODETABEK_MIN_LAT = -6.80
JABODETABEK_MAX_LAT = -5.90
JABODETABEK_MIN_LNG = 106.30
JABODETABEK_MAX_LNG = 107.30


def is_in_jabodetabek(lat: float, lng: float) -> bool:
    return (
        JABODETABEK_MIN_LAT <= lat <= JABODETABEK_MAX_LAT
        and JABODETABEK_MIN_LNG <= lng <= JABODETABEK_MAX_LNG
    )


def lonlat_to_tile(lon: float, lat: float, z: int = RADAR_ZOOM) -> Tuple[float, float]:
    """Convert (lon, lat) to fractional Web Mercator tile coordinates (x, y)."""
    n = 2**z
    x = (lon + 180.0) / 360.0 * n
    lat_r = math.radians(lat)
    y = (1.0 - math.asinh(math.tan(lat_r)) / math.pi) / 2.0 * n
    return x, y


def lonlat_to_global_px(
    lon: float, lat: float, z: int = RADAR_ZOOM, tile_size: int = TILE_SIZE
) -> Tuple[float, float]:
    """Convert (lon, lat) to global pixel coordinates (px_x, px_y) at zoom z."""
    tx, ty = lonlat_to_tile(lon, lat, z)
    return tx * tile_size, ty * tile_size


def meters_per_pixel(lat: float = -6.25, z: int = RADAR_ZOOM) -> float:
    """Ground resolution (meters/pixel) for 256px Web Mercator tiles at latitude."""
    earth_circumference_m = 40075016.686
    return (
        earth_circumference_m
        * math.cos(math.radians(lat))
        / (TILE_SIZE * (2**z))
    )


def covering_tiles_for_bbox(
    min_lat: float = JABODETABEK_MIN_LAT,
    max_lat: float = JABODETABEK_MAX_LAT,
    min_lng: float = JABODETABEK_MIN_LNG,
    max_lng: float = JABODETABEK_MAX_LNG,
    z: int = RADAR_ZOOM,
) -> List[Tuple[int, int]]:
    """Compute integer (x, y) tile indices covering the bounding box dynamically."""
    x_min_f, y_max_f = lonlat_to_tile(min_lng, min_lat, z)
    x_max_f, y_min_f = lonlat_to_tile(max_lng, max_lat, z)
    x0, x1 = int(math.floor(x_min_f)), int(math.floor(x_max_f))
    y0, y1 = int(math.floor(y_min_f)), int(math.floor(y_max_f))
    coords: List[Tuple[int, int]] = []
    for ty in range(y0, y1 + 1):
        for tx in range(x0, x1 + 1):
            coords.append((tx, ty))
    return coords
