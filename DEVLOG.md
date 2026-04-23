# DEVLOG

Append-only build log. Timestamped, terse, factual.

---

## 2026-04-22 — Phase 0 kickoff

**Environment verification (UM890 Pro, Fedora 43 KDE Spin):**

| Component               | Status                                                     |
|-------------------------|------------------------------------------------------------|
| Fedora release          | 43                                                         |
| Plasma                  | 6.6.4                                                      |
| Session                 | Wayland (`XDG_SESSION_TYPE=wayland`)                       |
| Audio server            | PipeWire 1.4.11 with PulseAudio compat layer               |
| `pipewire` / `pipewire-pulse` / `wireplumber` user services | active                       |
| Python                  | 3.14.3                                                     |
| Pillow                  | 11.3.0                                                     |
| KF6 frameworks          | 6.25.0 — kpackage, kdeclarative, ksvg, kquickcharts present|
| `plasma-workspace`      | installed                                                  |
| Reference wallpapers in `/usr/share/plasma/wallpapers/` | org.kde.image, org.kde.slideshow, org.kde.color, org.kde.haenau, org.kde.hunyango, org.kde.potd, org.kde.tiled |
| `git`                   | 2.53.0 — installed mid-Phase-0 by Caelum                   |
| `cava`                  | not installed (needed in Phase 6, ask first)               |
| `qt6-qtbase-devel` / `plasma-workspace-devel` | not installed             |

**Decisions:**

- LICENSE: **GPLv3** (Caelum's call, matches KDE ecosystem convention; protects against absorption into proprietary forks).
- **No C++ bridge for the Cava audio reader.** Phase 6 will use a pure-QML approach or a tiny Python sidecar — Caelum's call. This avoids the `qt6-qtbase-devel` / `plasma-workspace-devel` install and keeps the dev loop simple.
- Repo: local-only at `~/Projects/panthersden-wallpaper/`. No remote until Caelum manually strips personal info.

**Phase 0 work:** created repo dir, scaffolded `.gitignore`, `README.md`, `PROGRESS.md`, `DEVLOG.md`, `LICENSE` (GPLv3 full text), made initial commit, hit ⏸ PAUSE.

---

## 2026-04-22 — Phase 1: Asset generation

**Decisions:**

- **Clouds: blocky/angular** (Caelum's call) — built from chunky stair-step skylines (heights only change every 2 columns) with 2/3/4 px blocks for far/mid/near tiers respectively.
- **Two cloud color bases per silhouette**: `silver` (SILVER_WHITE body, ROYAL_PURPLE 1px bottom shadow, no top highlight) and `purple` (ROYAL_PURPLE body, SILVER_WHITE 1px top highlight, AMOLED_BLACK 1px bottom shadow). Same RNG seed per (tier, variant_idx), so silver and purple clouds of the same variant share a silhouette — opens the door to crossfading palettes during day/night transitions in Phase 3.
- **Silver clouds read flatter than purple ones** because there's no brighter-than-silver palette anchor for a top highlight. Flagged for Caelum at the Phase 1 PAUSE — options: accept (use silver clouds as "distant haze" tier only), thicken the bottom shadow, or extend the palette with one near-white intermediate.
- **Star atlas**: 1×1, 2×2, 3×3 solid SILVER_WHITE squares + a 4×4 "twinkle plus" (4×4 bbox with corners empty — fat plus shape). Per Caelum's spec, Phase 6 swaps stars to the plus on audio peaks instead of just brightening — more visual pop, no extra CPU.
- **Weather sprites**: 3×6 ELECTRIC_BLUE diagonal rain streak + SILVER_WHITE snow_1x1 and snow_2x2. Fog, lightning, and aurora are deferred to QML (no static asset needed — they're full-screen overlays / shaders).
- **Grid floor**: deferred to pure QML in Phase 2 (PROGRESS.md item already allowed this). Easier to handle scrolling perspective in QML than to bake a tiling texture.
- **Preview pipeline**: `python3 tools/generate_assets.py --preview` writes 8×-upscaled copies of every sprite plus a composite `tools/preview/sheet.png` for visual review. `tools/preview/` is gitignored — output is fully regeneratable.

**Output (25 sprites total):**
- `wallpaper/contents/images/clouds/` — 18 PNGs (`cloud_{far,mid,near}_{silver,purple}_{0,1,2}.png`)
- `wallpaper/contents/images/stars/` — 4 PNGs (`star_1x1.png`, `star_2x2.png`, `star_3x3.png`, `star_4x4_plus.png`)
- `wallpaper/contents/images/weather/` — 3 PNGs (`rain_streak.png`, `snow_1x1.png`, `snow_2x2.png`)

**Sprite size sanity check** (1x, max dims): far clouds 16×{2,4}, mid clouds 36×9, near clouds 64×16. Stars 1–4 px. Weather 1–6 px. All well under any reasonable atlas budget.

**Hit ⏸ PAUSE** for Caelum to review `tools/preview/sheet.png` and confirm aesthetic / decide on the silver-cloud flatness question.
