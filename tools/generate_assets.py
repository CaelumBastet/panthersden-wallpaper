#!/usr/bin/env python3
"""Generate all pixel-art sprites for the Panther's Den wallpaper.

Outputs land in `wallpaper/contents/images/{clouds,stars,weather}/` at 1x.
Pass `--preview` to also write 8x upscaled copies and a composite review
sheet to `tools/preview/` for eyeballing.

Style rules baked in:
- Palette-locked (5 anchors only).
- Integer pixel coords, no anti-aliasing.
- Clouds: blocky stair-step skylines built from 2-4px blocks.
  Silver clouds get a 1px ROYAL_PURPLE shadow rim along the bottom.
  Purple clouds get a 1px SILVER_WHITE highlight along the top and a
  1px AMOLED_BLACK shadow along the bottom.
- Stars: 1x1, 2x2, 3x3 solid SILVER_WHITE plus a 4x4 "twinkle plus"
  variant (corners empty). Phase 6 swaps stars to the plus on audio peaks.
- Rain: 3x6 diagonal ELECTRIC_BLUE streak.
- Snow: 1x1 and 2x2 SILVER_WHITE dots.
"""

from __future__ import annotations

import argparse
import os
import random
import sys
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw, ImageFont  # noqa: E402

from palette import (  # noqa: E402
    AMOLED_BLACK,
    ELECTRIC_BLUE,
    JADE_GREEN,
    ROYAL_PURPLE,
    SILVER_WHITE,
    RGB,
    with_alpha,
)

REPO_ROOT = Path(__file__).resolve().parent.parent
IMG_ROOT = REPO_ROOT / "wallpaper" / "contents" / "images"
PREVIEW_ROOT = Path(__file__).resolve().parent / "preview"

TRANSPARENT = (0, 0, 0, 0)


# ---------------------------------------------------------------------------
# Cloud generation
# ---------------------------------------------------------------------------


def chunky_skyline(
    cols: int, rng: random.Random, max_h: int, min_h: int = 1, step_every: int = 2
) -> list[int]:
    """Stair-step column-height array. Height only changes every `step_every` cols
    so the silhouette reads as deliberate chunks, not a noisy waveform."""
    h = rng.randint(min_h, max_h)
    out = []
    for c in range(cols):
        if c > 0 and c % step_every == 0:
            delta = rng.choice([-1, 0, 0, 1])
            h = max(min_h, min(max_h, h + delta))
        out.append(h)
    return out


def render_cloud(
    skyline: list[int],
    block: int,
    body: RGB,
    top_edge: RGB | None,
    bottom_edge: RGB | None,
) -> Image.Image:
    """Render a cloud sprite from a skyline of column heights (in blocks).
    Bottom edge is flat (clouds have flat undersides); top is the stair-step.
    """
    cols = len(skyline)
    max_h = max(skyline)
    w = cols * block
    h = max_h * block
    img = Image.new("RGBA", (w, h), TRANSPARENT)
    px = img.load()
    body_rgba = with_alpha(body, 255)
    top_rgba = with_alpha(top_edge, 255) if top_edge else None
    bot_rgba = with_alpha(bottom_edge, 255) if bottom_edge else None

    for c, col_h in enumerate(skyline):
        if col_h <= 0:
            continue
        col_top_y = (max_h - col_h) * block
        for x in range(c * block, (c + 1) * block):
            for y in range(col_top_y, h):
                if top_rgba is not None and y == col_top_y:
                    px[x, y] = top_rgba
                elif bot_rgba is not None and y == h - 1:
                    px[x, y] = bot_rgba
                else:
                    px[x, y] = body_rgba
    return img


CLOUD_TIERS = {
    # tier_name: (cols, max_h_blocks, block_px, variants_per_base)
    "far":  {"cols": 8,  "max_h": 2, "block": 2, "count": 3},
    "mid":  {"cols": 12, "max_h": 3, "block": 3, "count": 3},
    "near": {"cols": 16, "max_h": 4, "block": 4, "count": 3},
}

CLOUD_BASES = {
    "silver": {"body": SILVER_WHITE, "top": None,         "bottom": ROYAL_PURPLE},
    "purple": {"body": ROYAL_PURPLE, "top": SILVER_WHITE, "bottom": AMOLED_BLACK},
}


def make_clouds() -> list[tuple[str, Path, Image.Image]]:
    out = []
    for tier_name, p in CLOUD_TIERS.items():
        for variant_idx in range(p["count"]):
            # Seed only by (tier, variant_idx) so silver and purple variants
            # of "the same cloud" share a silhouette — useful if we ever want
            # to crossfade between palettes.
            seed = abs(hash((tier_name, variant_idx))) & 0xFFFF
            for base_name, colors in CLOUD_BASES.items():
                rng = random.Random(seed)
                skyline = chunky_skyline(p["cols"], rng, p["max_h"])
                img = render_cloud(
                    skyline,
                    p["block"],
                    colors["body"],
                    colors["top"],
                    colors["bottom"],
                )
                fn = IMG_ROOT / "clouds" / f"cloud_{tier_name}_{base_name}_{variant_idx}.png"
                img.save(fn)
                out.append((fn.name, fn, img))
    return out


# ---------------------------------------------------------------------------
# Stars
# ---------------------------------------------------------------------------


def make_stars() -> list[tuple[str, Path, Image.Image]]:
    out = []
    sw = with_alpha(SILVER_WHITE, 255)

    # 1x1, 2x2, 3x3 solid
    for size in (1, 2, 3):
        img = Image.new("RGBA", (size, size), sw)
        fn = IMG_ROOT / "stars" / f"star_{size}x{size}.png"
        img.save(fn)
        out.append((fn.name, fn, img))

    # 4x4 "twinkle plus" — 4x4 bounding box with corners empty
    img = Image.new("RGBA", (4, 4), TRANSPARENT)
    plus_mask = [
        (1, 0), (2, 0),
        (0, 1), (1, 1), (2, 1), (3, 1),
        (0, 2), (1, 2), (2, 2), (3, 2),
        (1, 3), (2, 3),
    ]
    for x, y in plus_mask:
        img.putpixel((x, y), sw)
    fn = IMG_ROOT / "stars" / "star_4x4_plus.png"
    img.save(fn)
    out.append((fn.name, fn, img))

    return out


# ---------------------------------------------------------------------------
# Weather particles
# ---------------------------------------------------------------------------


def make_weather() -> list[tuple[str, Path, Image.Image]]:
    out = []
    eb = with_alpha(ELECTRIC_BLUE, 255)
    sw = with_alpha(SILVER_WHITE, 255)

    # Rain: 3x6 diagonal streak (mostly vertical, 1px lateral drift over height).
    rain = Image.new("RGBA", (3, 6), TRANSPARENT)
    rain_pixels = [(0, 0), (0, 1), (1, 2), (1, 3), (2, 4), (2, 5)]
    for x, y in rain_pixels:
        rain.putpixel((x, y), eb)
    fn = IMG_ROOT / "weather" / "rain_streak.png"
    rain.save(fn)
    out.append((fn.name, fn, rain))

    # Snow: 1x1 and 2x2
    for size in (1, 2):
        img = Image.new("RGBA", (size, size), sw)
        fn = IMG_ROOT / "weather" / f"snow_{size}x{size}.png"
        img.save(fn)
        out.append((fn.name, fn, img))

    return out


# ---------------------------------------------------------------------------
# Preview sheet
# ---------------------------------------------------------------------------


def write_previews(
    groups: dict[str, list[tuple[str, Path, Image.Image]]],
    scale: int = 8,
) -> None:
    PREVIEW_ROOT.mkdir(parents=True, exist_ok=True)

    # 8x upscaled individual files
    for items in groups.values():
        for name, _, img in items:
            up = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
            up.save(PREVIEW_ROOT / f"{Path(name).stem}@{scale}x.png")

    # composite review sheet — group by category, lay out left-to-right with
    # checker-board background so transparency reads.
    pad = 16 * scale // 8
    label_h = 18
    bg_a = (32, 32, 32, 255)
    bg_b = (48, 48, 48, 255)

    try:
        font = ImageFont.load_default()
    except Exception:
        font = None

    # Per-group strips
    strips = []
    for group_name, items in groups.items():
        scaled = [
            (name, img.resize((img.width * scale, img.height * scale), Image.NEAREST))
            for name, _, img in items
        ]
        # height for this strip = label + max sprite height + pad
        max_h = max((up.height for _, up in scaled), default=scale)
        total_w = pad + sum(up.width + pad for _, up in scaled)
        total_h = label_h + max_h + pad * 2 + label_h  # title above + per-sprite labels below

        strip = Image.new("RGBA", (total_w, total_h), (24, 24, 24, 255))
        d = ImageDraw.Draw(strip)
        # checker bg in the sprite area
        sprite_y0 = label_h + pad
        sprite_y1 = sprite_y0 + max_h
        for cy in range(sprite_y0, sprite_y1, 16):
            for cx in range(0, total_w, 16):
                col = bg_a if ((cx // 16 + cy // 16) % 2 == 0) else bg_b
                d.rectangle([cx, cy, min(cx + 15, total_w - 1), min(cy + 15, sprite_y1 - 1)],
                            fill=col)

        if font:
            d.text((pad, 2), group_name, fill=(229, 229, 229, 255), font=font)

        x = pad
        for name, up in scaled:
            # vertical center within max_h
            y = sprite_y0 + (max_h - up.height) // 2
            strip.alpha_composite(up, (x, y))
            if font:
                d.text((x, sprite_y1 + 2), name, fill=(180, 180, 180, 255), font=font)
            x += up.width + pad

        strips.append(strip)

    # stack all strips vertically
    sheet_w = max(s.width for s in strips)
    sheet_h = sum(s.height for s in strips) + pad * (len(strips) + 1)
    sheet = Image.new("RGBA", (sheet_w, sheet_h), (16, 16, 16, 255))
    y = pad
    for s in strips:
        sheet.alpha_composite(s, (0, y))
        y += s.height + pad
    sheet_path = PREVIEW_ROOT / "sheet.png"
    sheet.save(sheet_path)
    print(f"  preview sheet: {sheet_path}")


# ---------------------------------------------------------------------------
# Entry
# ---------------------------------------------------------------------------


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--preview",
        action="store_true",
        help="also write 8x upscaled copies and a composite sheet to tools/preview/",
    )
    parser.add_argument(
        "--scale",
        type=int,
        default=8,
        help="preview upscale factor (default 8)",
    )
    args = parser.parse_args()

    for sub in ("clouds", "stars", "weather"):
        (IMG_ROOT / sub).mkdir(parents=True, exist_ok=True)

    print(f"writing assets under {IMG_ROOT.relative_to(REPO_ROOT)}/")
    clouds = make_clouds()
    stars = make_stars()
    weather = make_weather()

    for name, fn, img in clouds + stars + weather:
        print(f"  {fn.relative_to(REPO_ROOT)}  {img.width}x{img.height}")

    if args.preview:
        print(f"writing previews to {PREVIEW_ROOT.relative_to(REPO_ROOT)}/ at {args.scale}x")
        write_previews(
            {"clouds": clouds, "stars": stars, "weather": weather},
            scale=args.scale,
        )

    print(f"done — {len(clouds)} clouds, {len(stars)} stars, {len(weather)} weather sprites")
    return 0


if __name__ == "__main__":
    sys.exit(main())
