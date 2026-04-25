# Architecture

How the wallpaper is built, scene-by-scene and pipeline-by-pipeline.

## Overview

The Plasma wallpaper plugin lives entirely in `wallpaper/contents/ui/`. Everything else in the repo supports it:

- `wallpaper/` — the kpackage plugin (`metadata.json`, QML, images, kcfg)
- `tools/generate_assets.py` — procedural pixel-art sprite generator (Python + Pillow). Pre-generates all cloud / star / weather sprites under `wallpaper/contents/images/`. Run only when sprites change; output is committed.
- `tools/cava-config.conf` — cava config template (UID substituted at service start)
- `tools/panthersden-audio-bridge.py` — Python sidecar that bridges cava's raw output to a file the QML wallpaper can poll
- `systemd/*.service` — user-scope units for cava and the bridge
- `scripts/install.sh` / `uninstall.sh` / `dev-reload.sh` — packaging entry points

## Scene composition (main.qml)

`main.qml` is the root `WallpaperItem`. It owns the day/night `cyclePhase` and lays the scene out in z-order from back to front:

```
Sky                  (full background, gradient interpolated by cyclePhase)
Clouds               (3-tier parallax field, anchored to upper sky region)
Stars                (overlay, opacity gated by cyclePhase, swap sprite on audio peak)
ShootingStars        (overlay, night-only spawner)
Weather (z=5)        (overlay, swaps in active renderer via Loader)
floor (Rectangle)    (lower 30%, solid AMOLED black)
horizon (Rectangle)  (2px jade band at sky/floor seam)
Visualizer (z=6)     (mirrored EQ, fades in when audio active)
```

Subcomponents receive context as explicit `required property real cyclePhase` (and similar) — no document-scope id reads from inside subcomponent bindings, because that pattern silently broke in Phase 2 and we don't trust it without the `pragma ComponentBehavior: Bound` opt-in (see [`known-issues.md`](known-issues.md)).

### Day / night cycle

`cyclePhase` advances 0.0 → 1.0 over `cycleDurationSeconds` (kcfg, default 1800 s = 30 min) via a single root-level `NumberAnimation` with `loops: Animation.Infinite`. Phase ranges (proportional):

| Range | Phase | Default mapping (30-min cycle) |
|---|---|---|
| 0.00–0.15 | Deep night | 4.5 min |
| 0.15–0.25 | Dawn | 3 min |
| 0.25–0.75 | Day | 15 min |
| 0.75–0.85 | Dusk | 3 min |
| 0.85–1.00 | Night | 4.5 min |

Each subcomponent reads `cyclePhase` and computes its own per-phase response (sky color stops, star opacity, cloud opacity, aurora gating). No central state machine — phase is the single source of truth.

`Sky.qml` interpolates an 8-keyframe gradient (3 stops × 8 phases) — jade green appears as the bottom-stop color at the dawn AND dusk peaks (phase 0.20 and 0.80) for a brief horizon kiss.

### Clouds (parallax)

`Clouds.qml` instantiates 3 `CloudLayer.qml`s — far / mid / near — each scrolling at a different speed (6 / 14 / 28 px/s). Each layer uses a normalized `scrollNorm` 0..1 advancing via `NumberAnimation`; per-cloud `x` is computed as `layer.width - ((baseOffset + scrollNorm) % 1) * cycleDistance`. Cycle distance is `layer.width + 400` so clouds enter/exit cleanly off-screen. Animation only starts once `layer.width > 0` to avoid baking in zero-width duration.

`CloudLayer.qml` declares `pragma ComponentBehavior: Bound` so the Repeater delegate can resolve `layer.tier` / `layer.baseColor` from the enclosing scope. See [`known-issues.md`](known-issues.md) for why.

### Stars

`Stars.qml` instantiates 90 stars at deterministic positions via a Wang hash on `(seed + index)` — same screen size always renders the same star field across reloads. Per-star opacity is a `SequentialAnimation` with randomized swing (0.30–0.95) and period (0.8–2.6 s), multiplied with the global `_starOpacity(cyclePhase)` ramp. On `audioPeak`, every star's sprite source swaps to the 4×4 "twinkle plus" (more pop than brightening at zero CPU cost).

### Weather

`Weather.qml` is a state machine with a `Loader` that swaps in the active renderer:

- `idle` — Loader has no sourceComponent
- `rain` / `snow` / `fog` / `lightning` / `aurora` — Loader instantiates the matching `*Layer.qml`

Two timers drive the scheduler:
- `_idleTimer` fires after a random gap drawn from the `weatherFrequency` range (off / rare 60–90 min / normal 30–40 min / frequent 10–20 min). On fire, picks a random event (aurora gated to night) and transitions to active.
- `_activeTimer` fires after the event's random duration (60–180 s for rain/snow/fog/aurora; 8–25 s for lightning) and transitions back to idle, scheduling the next gap.

`forceWeather` (kcfg `debugForceWeather` or main.qml `_devForceWeather`) bypasses the scheduler and pins state to a single named event.

Each renderer is self-contained and fades in/out at lifecycle edges via a `Behavior on opacity` plus a `Component.onCompleted: opacity = 1`. Lightning loops strikes within its event window; the others run continuously.

### Audio pipeline

```
PipeWire
   │
   ▼
cava (raw 8-bit binary, 32 bars, 60 fps, mono)
   │  via fifo at $XDG_RUNTIME_DIR/panthersden-cava
   ▼
panthersden-audio-bridge.py
   │  reads frames, computes max-bar intensity, atomically writes
   │  "intensity,bar1,...,bar32\n" via tmp+rename
   ▼
$XDG_RUNTIME_DIR/panthersden-intensity
   │  polled at 30 fps via XHR (StandardPaths.RuntimeLocation)
   ▼
AudioReader.qml
   ├── intensity (0..1, raw)
   ├── peak (bool, edge-triggered + held 250ms with hysteresis)
   └── bars (length-32 array of 0..1)
       │
       ├── consumed by Stars.qml (peak → sprite swap)
       └── consumed by Visualizer.qml (bars → mirrored EQ)
```

Both renderers tolerate the bridge being absent (intensity=0, bars=[], scene runs unaffected).

The visualizer doubles cava's 32 bars to 64 visual columns by mirroring across the vertical center: bass-at-middle, treble-at-edges. Bar colors interpolate between the four visible palette anchors over a 14-second cycle, keyed off `dataIndex` so mirrored columns share their color.

## kcfg config

`wallpaper/contents/config/main.xml` declares all per-screen settings (cycle duration, weather frequency, audio toggle, debug forces). `main.qml` reads them as `configuration.<key>`. Two dev overrides in `main.qml` (`_devCycleDurationOverride`, `_devForceWeather`) let you pin values without editing kcfg — both default to 0/empty in committed code.

## Hot-reload reality

Plasma 6 caches compiled wallpaper QML in memory. `kpackagetool6 --upgrade` writes the new files but plasmashell won't pick them up. Re-selecting the wallpaper (even toggling away and back) doesn't reload either. The only reliable refresh is `systemctl --user restart plasma-plasmashell.service` — what `scripts/dev-reload.sh` does. Plasma sometimes crashes ungracefully during the restart but comes back up running the new code.
