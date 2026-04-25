# Panther's Den Wallpaper — Progress

## Phase 0: Environment verification
- [x] Confirmed Fedora 43, Plasma 6, Wayland session
- [x] Confirmed PipeWire is the audio server
- [x] Confirmed Qt 6 and Plasma dev headers available (or noted what's missing)
- [x] Created ~/Projects/panthersden-wallpaper/ and git init
- [x] .gitignore, README, PROGRESS, DEVLOG scaffolded and committed
- [ ] ⏸ PAUSE — confirm with Caelum before proceeding

## Phase 1: Asset generation
- [x] tools/palette.py written — 5 hex codes + interpolation helpers (sRGB lerp + gamma-correct lerp + nearest-anchor audit)
- [x] tools/generate_assets.py writes 3 tiers of cloud sprites (multiple shapes each) — 3 silver + 3 purple per tier × 3 tiers = 18 cloud sprites
- [x] Star sprite atlas (1x1, 2x2, 3x3 silver-white variants) — plus 4x4 "twinkle plus" added per Caelum's Phase 1 input
- [x] Rain + snow particle sprites — 1 rain streak (3x6 diagonal) + snow_1x1 + snow_2x2
- [x] Grid floor base texture (if not pure QML) — **deferred to pure QML in Phase 2** (more flexible scrolling perspective)
- [x] Assets land in wallpaper/contents/images/{clouds,stars,weather}/
- [x] Manually verified a few scaled up (`tools/preview/sheet.png`)
- [ ] ⏸ PAUSE — show Caelum scaled-up sprites, confirm aesthetic

## Phase 2: Plasma wallpaper scaffold + static scene
- [x] metadata.json — Plasma 6 schema (Id `org.bigcatos.panthersden`, GPL-3.0-or-later, English-only metadata)
- [x] main.xml config (cycleDurationSeconds, enableAudio, weatherFrequency, debugForceWeather, debugForcePhase)
- [x] main.qml static night: Sky gradient + Stars (90 deterministic) + sample purple cloud + GridFloor + jade horizon band
- [x] scripts/install.sh installs to ~/.local/share/plasma/wallpapers/ (uses kpackagetool6 if present, plain copy fallback; output now warns about the plasmashell-restart hot-reload gotcha)
- [x] Wallpaper appears in System Settings → Wallpaper → Type
- [x] Caelum selects it, sees static scene (after `systemctl --user restart plasma-plasmashell.service`)
- [x] ⏸ PAUSE — Caelum confirmed: jade horizon, AMOLED-black floor, sky/stars/cloud rendering correctly

## Phase 3: Day/night cycle
- [x] Cycle state machine (0.0 → 1.0 over configured duration) — `cyclePhase` real property + NumberAnimation on root
- [x] Sky gradient interpolates across 5 phases — 8-keyframe lerp (3 stops × 8 phases) with jade horizon kiss at dawn AND dusk
- [x] Stars fade in/out by phase — full at night, off in day, smooth ramps in dawn/dusk; visible:false during day to skip GPU work
- [x] Cloud tint shifts with time of day — sample cloud opacity 0.35 at night → 1.0 at day
- [x] ~~Grid brightness shifts subtly~~ — N/A (grid removed in Phase 2 per Caelum's preference)
- [x] Configurable duration works (test with 1-min fast cycle for debug) — confirmed via `_devCycleDurationOverride = 60`; reads `configuration.cycleDurationSeconds` (kcfg default 1800)
- [x] ⏸ PAUSE — Caelum watched 1-minute cycle, confirmed: colors good, cloud bright→dim, no QML errors

## Phase 4: Passive motion
- [x] Clouds parallax-scroll horizontally across 3 layers — fixed by `pragma ComponentBehavior: Bound` on CloudLayer.qml so Repeater delegates can resolve enclosing-scope ids (`layer.tier` etc.). See DEVLOG 2026-04-24 Phase 4 close entry.
- [x] ~~Grid scrolls toward viewer~~ — N/A (grid removed in Phase 2)
- [x] Ambient star flicker (non-audio) — per-star SequentialAnimation, swing 0.30..0.95, period 0.8–2.6 s, deterministic per-star phase
- [x] Shooting stars at random intervals, animate, fade — random color from 4 visible palette anchors per Caelum's spec override; spec cadence (30 s – 2 min) restored
- [x] ⏸ PAUSE — Caelum confirmed parallax cloud field looks good

## Phase 5: Weather system
- [x] Weather state machine (idle → event → cleanup → idle) — `Weather.qml` controller + `Loader` that swaps in the active renderer
- [x] Random scheduler, configurable frequency — `weatherFrequency` kcfg: off / rare (60–90 min) / normal (30–40 min) / frequent (10–20 min); normal cadence shifted from spec per Caelum
- [x] Rain renderer — 220 diagonal electric-blue streaks, per-drop speed/x jitter, 1.5s top-to-bottom for baseline drop
- [x] Snow renderer — 140 flakes mixing 1x1 and 2x2 sprites, slow drift + per-flake sine-wave horizontal sway
- [x] Fog renderer — silver + amoled-black balanced overlays for a true gray haze (no brightness lift), breathing pulse
- [x] Lightning renderer — purple pre-tint, 8–15 strobe-y bluish-white flashes per strike with per-flash brightness jitter + ~35% sub-burst chance, 2–7s strike cooldown
- [x] Aurora renderer (night-only) — soft atmospheric wash: 3 overlapping jade→purple gradient bands, each breathing at its own rhythm. Original segmented-curtain version scrapped per Caelum ("tacky")
- [x] Hidden debug option to force-trigger each event — `configuration.debugForceWeather` kcfg + `_devForceWeather` override in main.qml
- [x] ⏸ PAUSE — Caelum confirmed all five renderers via iterative dev-force testing

## Phase 6: Audio reactivity (Cava)
- [x] Cava installed and standalone-tested — `sudo dnf install cava` on Fedora 43, integrated via the bridge
- [x] panthersden-cava.service systemd user unit — runs cava with substituted UID config, restarts on failure
- [x] Cava config (`tools/cava-config.conf`) — 32 bars, 60 fps, raw 8-bit binary → fifo at `$XDG_RUNTIME_DIR/panthersden-cava`
- [x] Python audio bridge (`tools/panthersden-audio-bridge.py`) — reads cava fifo, writes `intensity,bar1,...,bar32` to `$XDG_RUNTIME_DIR/panthersden-intensity` via atomic tmp+rename
- [x] QML `AudioReader.qml` polls the intensity file at 30 fps via XHR — exposes `intensity` (0..1), `peak` (edge-triggered + held 250 ms), `bars` (length-32 array). Path resolved via `StandardPaths.RuntimeLocation` (no UID hardcoding)
- [x] Stars twinkle on audio peaks (night only) — `Stars.qml` swaps to `star_4x4_plus.png` when `audioPeak` is true; gated by cyclePhase in main.qml so day-time peaks don't fire
- [x] Graceful fallback on empty/missing pipe — XHR errors / NaN parse → intensity=0, bars=[], scene runs unaffected
- [x] Config panel toggle to disable audio reactivity — `enableAudio` kcfg drives `AudioReader.enabled`
- [x] **Bonus: `Visualizer.qml`** — mirrored EQ butterfly in the floor band. 64 visual columns (bars × 2, mirrored across vertical center: bass at the middle, treble at the edges). Bar colors interpolate between the four visible palette anchors with a slow rotation, keyed off dataIndex so mirrored columns share their color
- [x] ⏸ PAUSE — Caelum confirmed reactivity, visualizer, and asked for the visualizer mirroring tweak; all signed off

## Phase 7: Install/uninstall/dev scripts
- [x] `scripts/install.sh` installs wallpaper + audio bridge + systemd units + plasmashell drop-in; auto-enables and starts the cava + bridge services (idempotent; skips enable if cava isn't on PATH)
- [x] `scripts/uninstall.sh` reverses everything install.sh did — stops/disables services, removes unit files, removes the plasmashell drop-in (and rmdirs the empty drop-in directory), removes the audio bridge install dir, removes the generated cava config, removes runtime fifo + intensity file, removes the wallpaper plugin via kpackagetool6
- [x] `scripts/dev-reload.sh` calls install.sh then restarts plasmashell — one-shot for QML iteration
- [x] End-to-end tested on clean session — uninstall left zero residue (verified file-by-file), reinstall restored everything (services active, intensity flowing), plasmashell auto-restored Panther's Den as the active wallpaper after dev-reload
- [x] ⏸ PAUSE — Caelum confirmed clean state after the round-trip

## Phase 8: Polish and docs
- [x] README rewritten — install / iterate / uninstall / config / aesthetic / layout. No screenshots per Caelum's call (text-only).
- [x] `docs/architecture.md` — scene composition, day/night cycle, weather state machine, audio pipeline, hot-reload reality
- [x] `docs/palette.md` — 5-color palette, anchor roles per renderer, pixel-art discipline, palette-interpolation in-spirit rule, translucent overlay rule
- [x] `docs/known-issues.md` — Plasma 6 / Qt 6 gotchas (QML cache, ComponentBehavior, XHR file-read, Palette QtObject, console.log routing, NumberAnimation `to:` sampling, stub-files-first)
- [x] Code reviewed for hardcoded paths / personal info — zero `/home/<user>` paths, zero emails, zero hostname/machine refs in tracked source/config. DEVLOG/PROGRESS retain "Caelum" first-name references per Caelum's explicit call (the GitHub username already identifies the author).
- [x] Repo ready for optional manual public push — pushed to Caelum's GitHub
- [x] ⏸ DONE — Phase 8 closed, project shipped
