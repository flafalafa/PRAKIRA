"""RainViewer Universal Blue RGBA tile decoder to rain classes 0..4 (Bagian II.5)."""
from __future__ import annotations

from io import BytesIO
import numpy as np
from PIL import Image


def rgba_array_to_classes(rgba: np.ndarray) -> np.ndarray:
    """Map an (H, W, 4) uint8 RGBA array (Universal Blue scheme) to uint8 classes 0..4.

    Classes:
      0: No rain (transparent or below lowest reflectivity threshold)
      1: Light (< 2.5 mm/h) — pale cyan / light blue
      2: Moderate (2.5–7.5 mm/h) — royal/deep blue & green tones
      3: Heavy (7.5–25 mm/h) — yellow / amber / orange tones
      4: Very heavy (> 25 mm/h) — red / dark red / magenta / purple tones
    """
    if rgba.ndim != 3 or rgba.shape[2] < 4:
        raise ValueError("Expected (H, W, 4) RGBA array")

    r = rgba[:, :, 0].astype(np.int16)
    g = rgba[:, :, 1].astype(np.int16)
    b = rgba[:, :, 2].astype(np.int16)
    a = rgba[:, :, 3].astype(np.int16)

    classes = np.zeros(r.shape, dtype=np.uint8)
    opaque = a >= 32

    # Class 1 (light): high B/G pale cyan or light blue
    c1 = opaque & (b >= 140) & (r < 160)
    classes[c1] = 1

    # Class 2 (moderate): saturated mid/deep blue or green reflectivity
    c2 = opaque & (
        ((b >= 150) & (g < 150) & (r < 80))
        | ((g >= 140) & (r < 120) & (b < 140))
    )
    classes[c2] = 2

    # Class 3 (heavy): yellow / gold / orange (high R and G, low B)
    c3 = opaque & (r >= 180) & (g >= 110) & (b < 110)
    classes[c3] = 3

    # Class 4 (very heavy): red / crimson / magenta (high R, low G)
    c4 = opaque & (r >= 170) & (g < 110)
    classes[c4] = 4

    return classes


def decode_png_tile_to_classes(png_bytes: bytes) -> np.ndarray:
    """Decode raw 256x256 PNG tile bytes into a (256, 256) uint8 class array."""
    with Image.open(BytesIO(png_bytes)) as img:
        rgba = np.asarray(img.convert("RGBA"), dtype=np.uint8)
    return rgba_array_to_classes(rgba)
