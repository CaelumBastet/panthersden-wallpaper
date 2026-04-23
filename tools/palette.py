"""Panther's Den palette and color helpers.

Strict 5-color palette; intermediate hues are allowed in *visual content*
(skies, dawn/dusk gradients, aurora) but never in UI chrome.

All colors are sRGB. Helpers operate on (R, G, B) or (R, G, B, A) tuples
of 0-255 ints unless otherwise noted.
"""

from __future__ import annotations

from typing import Tuple

RGB = Tuple[int, int, int]
RGBA = Tuple[int, int, int, int]

# ---------------------------------------------------------------------------
# Palette anchors
# ---------------------------------------------------------------------------

AMOLED_BLACK: RGB = (0x00, 0x00, 0x00)
ELECTRIC_BLUE: RGB = (0x00, 0xB4, 0xD8)
SILVER_WHITE: RGB = (0xE5, 0xE5, 0xE5)
JADE_GREEN: RGB = (0x00, 0xE5, 0xA0)
ROYAL_PURPLE: RGB = (0x7B, 0x2F, 0xBE)

PALETTE: dict[str, RGB] = {
    "amoled_black": AMOLED_BLACK,
    "electric_blue": ELECTRIC_BLUE,
    "silver_white": SILVER_WHITE,
    "jade_green": JADE_GREEN,
    "royal_purple": ROYAL_PURPLE,
}

# ---------------------------------------------------------------------------
# Conversions
# ---------------------------------------------------------------------------


def hex_to_rgb(s: str) -> RGB:
    s = s.lstrip("#")
    if len(s) != 6:
        raise ValueError(f"expected 6-char hex, got {s!r}")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def rgb_to_hex(rgb: RGB) -> str:
    r, g, b = rgb
    return f"#{r:02X}{g:02X}{b:02X}"


def with_alpha(rgb: RGB, a: int) -> RGBA:
    return (rgb[0], rgb[1], rgb[2], _clamp8(a))


# ---------------------------------------------------------------------------
# Interpolation
# ---------------------------------------------------------------------------


def _clamp8(v: float) -> int:
    return max(0, min(255, int(round(v))))


def _clamp01(t: float) -> float:
    return max(0.0, min(1.0, t))


def lerp(a: RGB, b: RGB, t: float) -> RGB:
    """Plain per-channel linear interpolation in sRGB space.

    Cheap, predictable, and matches what most pixel-art tools do.
    Preferred for tinting palette anchors against each other.
    """
    t = _clamp01(t)
    return (
        _clamp8(a[0] + (b[0] - a[0]) * t),
        _clamp8(a[1] + (b[1] - a[1]) * t),
        _clamp8(a[2] + (b[2] - a[2]) * t),
    )


def _srgb_to_linear(c: int) -> float:
    f = c / 255.0
    return f / 12.92 if f <= 0.04045 else ((f + 0.055) / 1.055) ** 2.4


def _linear_to_srgb(f: float) -> int:
    f = max(0.0, min(1.0, f))
    s = f * 12.92 if f <= 0.0031308 else 1.055 * (f ** (1 / 2.4)) - 0.055
    return _clamp8(s * 255)


def gamma_lerp(a: RGB, b: RGB, t: float) -> RGB:
    """Perceptually-correct interpolation via linear color space.

    Use this for long sky gradients (dawn/dusk transitions across many
    intermediate colors) where sRGB lerp produces muddy mid-tones.
    """
    t = _clamp01(t)
    al = tuple(_srgb_to_linear(c) for c in a)
    bl = tuple(_srgb_to_linear(c) for c in b)
    return (
        _linear_to_srgb(al[0] + (bl[0] - al[0]) * t),
        _linear_to_srgb(al[1] + (bl[1] - al[1]) * t),
        _linear_to_srgb(al[2] + (bl[2] - al[2]) * t),
    )


def mix_rgba(a: RGBA, b: RGBA, t: float) -> RGBA:
    """Linear interpolation including alpha. Convenience for premultiplied
    work; not perceptually corrected."""
    t = _clamp01(t)
    return (
        _clamp8(a[0] + (b[0] - a[0]) * t),
        _clamp8(a[1] + (b[1] - a[1]) * t),
        _clamp8(a[2] + (b[2] - a[2]) * t),
        _clamp8(a[3] + (b[3] - a[3]) * t),
    )


# ---------------------------------------------------------------------------
# Palette discipline check
# ---------------------------------------------------------------------------


def nearest_palette(rgb: RGB) -> tuple[str, RGB, float]:
    """Return (name, rgb, distance) of the closest palette anchor.

    Uses straight Euclidean distance in sRGB — good enough for snap-to-palette
    audits during asset generation.
    """
    best_name = ""
    best_rgb = AMOLED_BLACK
    best_d = float("inf")
    for name, anchor in PALETTE.items():
        dr = rgb[0] - anchor[0]
        dg = rgb[1] - anchor[1]
        db = rgb[2] - anchor[2]
        d = (dr * dr + dg * dg + db * db) ** 0.5
        if d < best_d:
            best_d = d
            best_name = name
            best_rgb = anchor
    return best_name, best_rgb, best_d


if __name__ == "__main__":
    # quick smoke test
    print("Palette:")
    for name, rgb in PALETTE.items():
        print(f"  {name:14s} {rgb_to_hex(rgb)}  rgb{rgb}")
    print()
    print("lerp(black -> blue, 0.5):", rgb_to_hex(lerp(AMOLED_BLACK, ELECTRIC_BLUE, 0.5)))
    print("gamma_lerp(black -> blue, 0.5):", rgb_to_hex(gamma_lerp(AMOLED_BLACK, ELECTRIC_BLUE, 0.5)))
    print("nearest_palette(#101820):", nearest_palette(hex_to_rgb("#101820")))
