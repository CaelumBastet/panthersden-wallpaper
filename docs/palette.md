# Palette

The wallpaper holds itself to a strict 5-color palette. The list is short on purpose; everything else flows from these.

| Color          | Hex       | Used for                                                              |
|----------------|-----------|-----------------------------------------------------------------------|
| AMOLED Black   | `#000000` | Deep sky top, floor band, sprite outlines and shadows                 |
| Electric Blue  | `#00B4D8` | Lower sky, lightning underlay, visualizer color cycle                 |
| Silver White   | `#E5E5E5` | Stars, cloud highlights, fog wash, lightning softener                 |
| Jade Green     | `#00E5A0` | Aurora primary, horizon band, visualizer color cycle                  |
| Royal Purple   | `#7B2FBE` | Aurora secondary, cloud bodies, lightning pre-tint, visualizer cycle  |

The palette is mirrored in two places that must stay in sync:
- `tools/palette.py` — Python anchors used by the asset generator
- The `readonly property color` declarations on the root `WallpaperItem` in `wallpaper/contents/ui/main.qml` — the QML anchors, used directly via hex literals throughout the scene

There's no central palette singleton in QML — see [`known-issues.md`](known-issues.md) for the Plasma 6 scoping reason. Keeping them in sync is manual but cheap (5 hex codes).

## Anchor roles

### Cloud shading (split)

Clouds come in two color bases per silhouette:

- **Silver clouds** — body in Silver White, 1px Royal Purple shadow at the bottom edge, **no top highlight**. Read as flatter / more distant.
- **Purple clouds** — body in Royal Purple, 1px Silver White highlight at the top edge, 1px AMOLED Black shadow at the bottom. Read as chunkier / closer.

The flatness asymmetry is deliberate — there's no brighter-than-silver palette anchor to use as a top highlight on silver clouds, so silver acts as the "distant haze" tier and purple carries the chunky 3D look. Don't introduce a near-white intermediate to "fix" this; the asymmetry is part of the look.

### Aurora (signature)

Two colors only: Jade Green at the bottom of each ribbon, Royal Purple at the top, with translucent transparent stops between. Three overlapping bands breathe at independent rhythms (4.5 / 5.5 / 6.5 s half-cycles, phase-staggered). The "wash" approach replaced an earlier gridded-curtain version that read as gridded color stripes rather than as aurora.

### Lightning (bluish-white)

The flash is layered: Electric Blue at full opacity as the base, Silver White at 0.7 opacity on top as the softener. Net effect reads as bluish-white without any non-palette intermediate. Pre-tint (during build-up) is Royal Purple at low opacity.

### Fog (true gray)

Pure Silver White overlay reads as the screen brightening — not what fog should feel like. The fix is to balance Silver White (~0.20 opacity) with slightly heavier AMOLED Black (~0.22 opacity), both pulsing together. Silver desaturates colors; black anchors the brightness; the net wash reads as gray haze without a brightness lift.

### Visualizer (cycle through anchors)

The four visible anchors (Electric Blue → Jade Green → Royal Purple → Silver White → loop) cycle smoothly with a 14-second period. Each bar's color is `dataIndex`-keyed so mirrored columns always share their color and the butterfly symmetry holds.

## Pixel-art discipline

For sprites and rendered shapes:

- `smooth: false` and `mipmap: false` on every `Image`
- Integer pixel coordinates (`Math.floor` everywhere positions are computed)
- Nearest-neighbor scaling only — sprites are authored at 1× and scaled by integer factors per layer
- No blur, glow, or drop-shadow effects
- All sprite colors come from the 5 anchors only — no in-between tones, no anti-aliased edges

## Palette interpolation (in-spirit)

The strict 5-color rule applies to **anchors used**, not the resulting pixel values. Smooth interpolation between two palette anchors is in-spirit — it doesn't introduce a new anchor, it just moves through the space between two existing ones. Two places where this matters:

- **Aurora gradient bands** (Phase 5) — `Gradient` with translucent jade↔purple stops
- **Visualizer color cycle** (Phase 6) — RGB lerp between adjacent palette anchors as the cycle drifts

Don't read this as license to add new anchors. Pure-saturation rainbows, magenta/cyan transitions, and orange/red are still out. The constraint is the discrete anchor set, not the rendered pixel histogram.

## Translucent overlays

Atmospheric overlays (fog, lightning flash, lightning pre-tint, aurora wash) are inherently semi-transparent. The palette discipline still applies to which **color** is used, but opacity is a free parameter. Don't try to mimic translucency by introducing washed-out anchor variants — use the actual palette anchors with `opacity` directly.
