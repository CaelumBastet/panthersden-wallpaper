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

## Phase 4: Passive motion (IN PROGRESS — paused 2026-04-22 night)
- [~] Clouds parallax-scroll horizontally across 3 layers — **BROKEN, Repeater delegates not rendering. See DEVLOG 2026-04-22 Phase 4 entry.**
- [x] ~~Grid scrolls toward viewer~~ — N/A (grid removed in Phase 2)
- [x] Ambient star flicker (non-audio) — per-star SequentialAnimation, swing 0.30..0.95, period 0.8–2.6 s, deterministic per-star phase
- [x] Shooting stars at random intervals, animate, fade — random color from 4 visible palette anchors per Caelum's spec override; dev cadence 5–18 s (spec calls for 30 s – 2 min, restored before commit)
- [ ] ⏸ PAUSE — Caelum confirms motion (pending: clouds)

**Diagnostic cruft currently in `CloudLayer.qml` (strip after clouds render):**
- Faint per-tier tinted `Rectangle` backdrops (red/green/blue at 0x1A alpha)
- On-screen `Text` overlay showing each layer's W/H/cycleDistance/count
- One hardcoded sanity `Image` per layer at fixed x/y=200
- One hardcoded diagnostic cloud in `Clouds.qml` (top-left, z=99)

**Dev override values to revert before Phase 4 closes:**
- `_devCycleDurationOverride = 60` → reset to `0`
- `ShootingStars { spawnIntervalMin: 5000; spawnIntervalMax: 18000 }` → drop to use defaults (30 000 / 120 000)

## Phase 5: Weather system
- [ ] Weather state machine (idle → event → cleanup → idle)
- [ ] Random scheduler, configurable frequency
- [ ] Rain renderer
- [ ] Snow renderer
- [ ] Fog renderer
- [ ] Lightning renderer (pre-flash + flash)
- [ ] Aurora renderer (night-only)
- [ ] Hidden debug option to force-trigger each event
- [ ] ⏸ PAUSE — Caelum triggers each manually, confirms all five

## Phase 6: Audio reactivity (Cava)
- [ ] Cava installed and standalone-tested
- [ ] panthersden-cava.service systemd unit
- [ ] Cava config (tools/cava-config.conf) — raw binary → pipe
- [ ] QML AudioReader reads pipe, computes intensity
- [ ] Stars twinkle on audio peaks (night only)
- [ ] Graceful fallback on empty/missing pipe
- [ ] Config panel toggle to disable audio reactivity
- [ ] ⏸ PAUSE — Caelum plays music, confirms response

## Phase 7: Install/uninstall/dev scripts
- [ ] scripts/install.sh installs wallpaper + service, enables service
- [ ] scripts/uninstall.sh removes everything
- [ ] scripts/dev-reload.sh reinstalls + restarts plasmashell
- [ ] End-to-end tested on clean session
- [ ] ⏸ PAUSE — Caelum runs uninstall then install, confirms clean state

## Phase 8: Polish and docs
- [ ] README with screenshots (Caelum provides), install, troubleshooting
- [ ] docs/architecture.md
- [ ] docs/palette.md
- [ ] docs/known-issues.md
- [ ] Code reviewed for hardcoded paths / personal info
- [ ] Repo ready for optional manual public push
- [ ] ⏸ DONE — final review with Caelum
