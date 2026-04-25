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

---

## 2026-04-22 — Phase 2: Plasma scaffold + static scene

**Decisions:**

- **Plugin Id**: `org.bigcatos.panthersden`. Reverse-domain-ish under "BigcatOS" (the umbrella aesthetic family). Author field also "BigcatOS" — scrub-clean for any future public push, no Caelum-personal info baked in.
- **Studied references**: `/usr/share/plasma/wallpapers/org.kde.haenau` for Plasma 6 wallpaper plugin shape (`WallpaperItem` from `org.kde.plasma.plasmoid`, `wallpaper.configuration.<key>` for config access), `org.kde.image` for `main.xml` kcfg conventions.
- **Palette as a regular QtObject** in `ui/Palette.qml`, instantiated as `Palette { id: pal }` at the root and passed down via `required property var pal` on each subcomponent. Avoids the qmldir overhead of a real `pragma Singleton`. Mirror of `tools/palette.py` — kept in sync by hand for now (5 hex codes, low blast radius if they drift).
- **Per-component layout instead of a monolithic main.qml** even at Phase 2: `Sky.qml`, `Stars.qml`, `GridFloor.qml`. Costs ~20 lines now, saves a refactor in Phase 3/4 when each gets time-of-day / animation logic.
- **Stars deterministic from a hash**, not `Math.random()`. Layout is stable across reloads, which means the same screen size always renders the same star field — no flicker on re-paint. Phase 4 ambient flicker layers on top of stable positions.
- **Grid floor is pure QML Canvas** with Bresenham `fillRect`-per-pixel line drawing — guarantees crisp 1px lines regardless of GPU smoothing. Vanishing point at top-center of the grid region (i.e. at the horizon). Spokes spread `2.2×` past the screen width so they exit through the side edges instead of all converging at the bottom — better depth read.
- **Cloud scale = 4×** with `smooth: false` and `transformOrigin: TopLeft`. Per-element scaling rather than a global pixel-doubled viewport — simpler, lets stars stay at native 1×1 pixels (authentic point-lights).
- **Horizon band drawn LAST** so it overlays both the sky bleed and the grid's top edge — clean seam.
- **Config schema** ships now with `cycleDurationSeconds`, `enableAudio`, `weatherFrequency`, plus two debug toggles (`debugForcePhase`, `debugForceWeather`) so Phase 3/5 dev cycles don't need a schema migration.
- **install.sh** uses `kpackagetool6 -t Plasma/Wallpaper --install / --upgrade`. Plain copy fallback if the tool is missing. Honors `XDG_DATA_HOME`, no hardcoded `/home/caelum`.

**Verification:**
- `metadata.json` parses as JSON; `main.xml` parses as XML.
- `kpackagetool6 --install` reported success. 32 files in `~/.local/share/plasma/wallpapers/org.bigcatos.panthersden/`.
- QML lint deferred (`qmllint6` not installed; `qt6-qtdeclarative-tools` not pulled in by base Qt6). Plasma will surface any QML errors in its journalctl logs when Caelum selects the wallpaper.

**Hit ⏸ PAUSE** for Caelum to open System Settings → Wallpaper, select Panther's Den, and confirm the static night scene renders.

---

## 2026-04-22 — Phase 2 fix-up: palette QtObject + grid removal

**Caelum's report at the Phase 2 PAUSE**: "horizon band shows as white not jade green; no grid floor showing (and I like it without the grid)."

**Root cause**: Plasma logs (`journalctl --user -t plasma-plasmashell`) showed:
```
Sky.qml:16: TypeError: Cannot read property 'amoledBlack' of undefined
main.qml:65:9: Unable to assign [undefined] to QColor
GridFloor.qml:36: TypeError: Cannot read property 'electricBlue' of undefined
```
`Palette { id: pal }` as a child of `WallpaperItem` did NOT make `pal` resolvable in sibling id-scope. Best guess: QtObject children of a Plasma item subtype aren't added to `data`, so the id stays invisible to siblings. `pal.jadeGreen` → undefined → Rectangle.color defaulted to its built-in white. Same root cause for the Canvas grid (no fillStyle = no painting).

**Fix**: deleted `Palette.qml`, inlined the 5 palette colors as `readonly property color` on the root WallpaperItem, and switched subcomponents from `required property var pal` to `required property var scene` (passing `scene: root`) so they reach the palette through the scene root.

**Also done**: deleted `GridFloor.qml` and replaced the bottom-30% region with a solid AMOLED-black `Rectangle`, since Caelum prefers the look without the Tron grid. Jade horizon band remains as the seam between sky and floor.

**Files changed**: rewrote `main.qml`, `Sky.qml`, `Stars.qml`; deleted `Palette.qml`, `GridFloor.qml`. `kpackagetool6 --upgrade` correctly removed the deleted files from the install dir.

---

## 2026-04-22 — Phase 2 fix-up #2: hot-reload gotcha + final hardcoded-color rewrite

**Caelum re-tested** after the palette inlining fix and reported the same broken state — white horizon, blue extending below it. Re-selecting the wallpaper (even toggling to a different one and back, then re-applying) did not pick up the new code.

**Diagnosis**: `kpackagetool6 -t Plasma/Wallpaper --upgrade` writes the new files correctly (verified by `cat`-ing the installed `main.qml`), but plasmashell caches the compiled wallpaper QML in memory and won't reload an already-loaded plugin. There is no on-disk `~/.cache/qmlcache/` to clear; the cache is in the running plasmashell process itself.

**Fix**:
1. Rewrote `main.qml` and `Sky.qml` with **hardcoded hex literals everywhere** for the visible Phase 2 bindings — no `root.X` indirection at all. The 5 palette anchors stay declared on `root` for Phase 3+ to grow into, but no Phase 2 binding goes through them, so the visible scene survives even if WallpaperItem is silently dropping custom property reads (still the working theory; we'll re-test the indirection in Phase 3 once we have a hot-reload helper).
2. Switched to anchors throughout (`anchors.top: sky.bottom` etc.) instead of computed `root.horizonY` properties — single source of truth (`sky.bottom`) for the horizon position.
3. Caelum ran `systemctl --user restart plasma-plasmashell.service` and the new code took. Jade horizon, AMOLED-black floor, sky/stars/cloud correctly placed in the upper 70%.

**Process change**: updated `install.sh`'s closing hint to spell out the hot-reload requirement (instead of presenting it as an "if it doesn't appear" fallback). The canonical `scripts/dev-reload.sh` lands in Phase 7; until then, manually run the restart after every reinstall.

**Phase 2 closed.**

---

## 2026-04-22 — Phase 3: day/night cycle

**Design:**

- `cyclePhase` is a `real` property on the root WallpaperItem, advanced 0.0 → 1.0 over `cycleDurationSeconds` by a looped `NumberAnimation`. No timer, no manual delta math — QML's animation framework handles smoothness and catch-up if the GUI thread stalls.
- **5 phases** per the spec: deep night (0.00–0.15) → dawn (0.15–0.25) → day (0.25–0.75) → dusk (0.75–0.85) → night (0.85–1.00). Sky and Stars compute their own per-phase response from `cyclePhase` so each subcomponent is self-contained.
- **Sky.qml** uses 8 keyframes (3 stop colors × 8 phases) with linear interpolation in sRGB. The 0.0 and 1.0 keyframes match so the cycle seam is invisible. **Jade green (#00E5A0) appears as the bottom-stop color at the dawn AND dusk peaks (phase 0.20 and 0.80)** — that's the spec's "brief golden-jade horizon" landing as a horizon kiss for ~6s of the 1-min test cycle.
- **Stars.qml** is one big `Item` with `opacity` driven by phase: 1.0 night, ramp down through dawn, 0.0 day, ramp up through dusk. `visible: opacity > 0.001` skips GPU rendering entirely during day.
- **Cloud opacity** rides the same phase curve (0.35 night → 1.0 day). Phase 4 will replace this single cloud with a 3-layer parallax field that uses both silver and purple cloud variants.
- **Configuration**: `configuration.cycleDurationSeconds` is read at root, with a `_devCycleDurationOverride` int property that, when non-zero, overrides the kcfg value for fast-cycle testing. After Phase 3 PAUSE confirmation, `_devCycleDurationOverride` is set back to 0 so the kcfg default (1800 s = 30 min) takes over.
- **debugForcePhase**: when set to "night"/"dawn"/"day"/"dusk", stops the animation and snaps `cyclePhase` to the center of that phase. Lets us isolate any single phase for visual debug without waiting.
- **Pattern caution learned in Phase 2 carried forward**: subcomponents take values via typed `required property real cyclePhase` (passed explicitly from main.qml as `cyclePhase: root.cyclePhase`). No id-scope `root.X` reads from inside subcomponent bindings — that pattern silently broke in Phase 2 and we don't trust it until proven safe.

**Verification:**
- Caelum tested with `_devCycleDurationOverride = 60` (1-min cycle).
- `systemctl --user restart plasma-plasmashell.service` initially crashed plasmashell ungracefully (probably a race between containment teardown and reload), but plasmashell came back up running the new code — effectively a clean restart.
- Caelum watched the cycle transition into day, then back to night. Colors good. Cloud bright at day, dim at night. No QML errors in journalctl.

**Phase 3 closed.** `_devCycleDurationOverride` reset to 0 — wallpaper now uses the kcfg default of 1800 s (30 min) until config UI ships in Phase 8.

---

## 2026-04-22 — Phase 4: passive motion (IN PROGRESS — paused for the night)

### What works

- **Stars ambient flicker** (Stars.qml): per-star `SequentialAnimation on opacity` with deterministic per-star period (0.8 s – 2.6 s) and dim point (0.30 – 0.65 → cranked from initial 0.55 – 0.80 per Caelum). InOutSine easing. Multiplies cleanly with the master phase-driven opacity. Confirmed visible.
- **ShootingStars + ShootingStar** (ShootingStars.qml + ShootingStar.qml): random-color streaks (electric blue / silver white / jade green / royal purple — Caelum's spec override for pizzazz) firing on a randomized timer during night phases. Trail of 6 small `Rectangle` segments lagging the head along a straight start→end vector via shared `progress` 0..1. Per-fire random angle (30°–60°), random direction, random duration (400–800 ms). Confirmed visible.
- **Day/night cycle** continues to drive Stars / cloud opacity correctly through transitions.
- `_devCycleDurationOverride = 60` is in main.qml for testing; reset to 0 before Phase 4 closes.

### What's broken — cloud parallax (Clouds.qml + CloudLayer.qml)

**Symptom**: zero `Repeater` delegate clouds render. Hardcoded `Image` children of CloudLayer (added as a sanity check) DO render with the same `Qt.resolvedUrl` source pattern. The on-screen Text overlay confirms each layer has valid dimensions: `W=2560 H=1007 cycleDist=2960 count=8/6/4`. Faint tint backdrops also render. So:

- ✅ CloudLayer instantiates (3 instances visible via tints + text)
- ✅ Layers have correct geometry
- ✅ `layer.tier` and `layer.baseColor` resolve (hardcoded clouds use them, render the right sprites)
- ✅ `Qt.resolvedUrl(...)` works for cloud paths
- ❌ Repeater delegates render zero `Image` items

**What's been tried**:
1. Switched cloud x math from baked-in `to: cycleDistance` (NumberAnimation `to:` only evaluates at start, locking in stale `layer.width=0` value) to normalized `scrollNorm` 0..1 with `cycleDistance` re-read fresh per cloud each frame. Did not fix.
2. Wrapped source URL in `Qt.resolvedUrl()` explicitly in case dynamically-constructed strings don't auto-resolve relative URLs in Repeater scope. Did not fix.
3. Added `required property int index` to the delegate (Qt 6 deprecates implicit context property propagation into delegates, especially in newer minor versions). Did not fix.
4. Verified plasmashell logs: `console.log()` from QML wallpapers does NOT flow to `journalctl` (likely needs `QT_LOGGING_RULES="qml.debug=true"` env var on the plasmashell systemd user unit). Switched to visual debugging — on-screen `Text` element shows live property values, tinted `Rectangle` backdrops show layer bounds. This pattern works and should be the default debug approach for Plasma wallpaper QML going forward.

**Hot-reload reminder confirmed**: `systemctl --user restart plasma-plasmashell.service` is required after every reinstall to flush plasmashell's in-memory QML cache. Re-selecting the wallpaper does not work. Plasma sometimes crashes ungracefully during restart but comes back up running the new code.

### Tomorrow — debug plan in priority order

1. **Replace the delegate with a trivial colored Rectangle** (no Image, no index, hardcoded color): does the Repeater instantiate ANY delegate at all? If no rectangles, the Repeater itself is failing.
2. Add `Component.onCompleted: console.log("Repeater built", count)` on the Repeater (and a Text overlay showing the same count, since console.log doesn't flow). If count is wrong, the model isn't reading.
3. Try `model: 3` with a fully hardcoded source path in the delegate (no concatenation at all). If those render, the issue is in the dynamic source URL or `index` propagation.
4. If steps 1–3 still fail: bypass Repeater entirely — instantiate clouds via `Component.createObject` in a JS loop in `Component.onCompleted`. This avoids whatever quirky Repeater-in-Plasma-WallpaperItem interaction is biting us.
5. As a fallback if nothing else works: hardcode N Image instances per layer. Less elegant but ships a working parallax field.

### Cleanup checklist when clouds render

- [ ] Strip "DIAGNOSTIC AIDS" block from CloudLayer.qml (tint Rectangle, Text overlay, hardcoded sanity Image)
- [ ] Strip the diagnostic cloud + `Component.onCompleted` log from Clouds.qml
- [ ] Reset `_devCycleDurationOverride` to 0 in main.qml
- [ ] Drop `spawnIntervalMin/Max` overrides on `ShootingStars` in main.qml so spec defaults (30 s / 120 s) take over
- [ ] Re-test with full-cycle (30 min) and standard shooting star cadence
- [ ] Commit Phase 4 properly (this WIP commit will be in history but the next one closes the phase)

### Repo state at pause

- 6 commits on main; this WIP commit will be the 7th
- Phase 4 in-progress; clouds broken; stars + shooting stars working; day/night cycle working
- Wallpaper currently installed and running with diagnostic aids visible on screen — Caelum can switch to a different wallpaper for the night if the loud overlay is annoying.

---

## 2026-04-24 — Phase 4 close: Repeater delegates + ComponentBehavior gotcha

**Root cause of yesterday's broken cloud parallax**: in Qt 6, `Component`-instantiated delegates (Repeater, ListView, Loader, etc.) do NOT bind to the enclosing document's id scope by default. References inside the delegate to ids declared in the surrounding `.qml` file (in our case `layer`, the id of the CloudLayer's root Item) silently resolve to `undefined`. The delegate still builds — `index` and `parent` work because they're context-injected — but every binding that goes through `layer.<X>` evaluates to `undefined`, and since `undefined === "far"` is `false`, ternaries collapse to the else branch.

**Fix**: one line at the top of `CloudLayer.qml`:
```qml
pragma ComponentBehavior: Bound
```
With this pragma, ids declared in the document scope (`layer`) become reachable from inside Repeater delegates.

**How we found it**: per yesterday's debug plan, step 1 — replaced the Image delegate with a trivial Rectangle whose color and y depended on `layer.tier`. The Repeater built the right number of delegates (counts 8 / 6 / 4 confirmed via on-screen Text overlay), but every rectangle rendered as the *near* color (magenta) at the *near* y position (170 px), stacked on the 8 distinct x positions from `x = 100 + index * 90`. That pattern only fits if `layer.tier === "far"` and `layer.tier === "mid"` were both `false` — i.e. `layer.tier` was undefined — sending every delegate to the else branch. Adding the pragma immediately split the rectangles into yellow / cyan / magenta rows at three distinct y values, confirming the diagnosis. Restored the Image delegate with no further changes; clouds rendered.

**Why we didn't catch this earlier**: the Repeater itself can read `layer.cloudCount` (binding lives on the Repeater, in document scope) — that's what produced the correct 8 / 6 / 4 counts and made it look like the model was wired up fine. The scope problem only kicks in for bindings *inside* the delegate. And it fails silently — no QML error, no journalctl warning — because `undefined` is a perfectly valid evaluation result.

**Process win**: visual debugging via on-screen Text overlays + tinted Rectangle backdrops + bright-color Rectangle delegates worked beautifully when console.log doesn't flow to journalctl. This is now the default tactic for Plasma wallpaper QML debugging.

**Cleanup performed**:
- Stripped DIAGNOSTIC AIDS block from `CloudLayer.qml` (tint Rectangle, geometry Text, hardcoded sanity Image, `Component.onCompleted` log).
- Stripped diagnostic cloud + `Component.onCompleted` from `Clouds.qml`.
- Reset `_devCycleDurationOverride` from 60 → 0 in `main.qml` (production cycle = kcfg default 1800 s = 30 min).
- Dropped `spawnIntervalMin/Max` overrides on `ShootingStars` so spec defaults (30 s / 120 s) apply.
- Kept the multi-paragraph pragma comment in `CloudLayer.qml` — this gotcha cost a session, future-us deserves the warning.

**Caelum's QA**: confirmed clouds scrolling, three speeds visible, parallax good. Stars + horizon unchanged. Brief follow-up question about perceived speed inversion (mid+far feeling faster than near) — explained as a perception bias from cloud-count asymmetry (8 small clouds doing tiny motions feel "busier" than 4 large ones doing big sweeps). Spec values (6 / 14 / 28 px/sec) retained.

**Phase 4 closed.** Stars + shooting stars + day-night cycle + cloud parallax all working. Next: Phase 5 (weather system).

---

## 2026-04-24 — Phase 5: weather system

**Architecture:**

- `Weather.qml` — top-level controller. Holds `state` (`"idle"` or one of the 5 event names), an inter-event Timer, and a `Loader` that swaps in the active renderer. Applies `debugForceWeather` / `_devForceWeather` override by pinning state and halting the scheduler.
- 5 renderer files (`RainLayer`, `SnowLayer`, `FogLayer`, `LightningLayer`, `AuroraLayer`), each self-contained under `ui/`. Renderers that need cycle context (`AuroraLayer.cyclePhase`) receive it explicitly.
- Qt 6 ComponentBehavior gotcha resurfaced: `Component { ... AuroraLayer { cyclePhase: weather.cyclePhase } }` bindings inside Weather.qml reach document-scope ids and need `pragma ComponentBehavior: Bound` just like the Repeater delegates in CloudLayer. Added the pragma preemptively based on the Phase 4 lesson — no bugs from this this time.
- `_devForceWeather` string property in main.qml mirrors the cycle-duration override pattern: non-empty value pins the named renderer for dev testing, empty string lets the scheduler run normally. Removed before commit.
- Initial rollout failed: wrote Weather.qml referencing 5 renderer types but only created RainLayer.qml. Plasma loaded Weather → unresolved `FogLayer is not a type` → whole main.qml errored → black screen. Fixed by creating one-line stub files (`Item {}`) for the four unbuilt renderers, then filling them in one at a time. **Lesson: when a controller references N subtypes, create stubs for all N before wiring the controller, even if implementing them incrementally.**

**Renderer design calls (all Caelum-driven via iteration):**

- **Rain** landed first try at 220 drops / 1.5 s traverse / scale 2. "Looks good for simple rain" — Caelum noted that if we ever add a "thunderstorm" combined event in a future phase, density should bump.
- **Snow** landed first try at 140 flakes mixing 1×1 / 2×2 sprites, 18 s traverse, sine-wave sway amplitude 6–20 px.
- **Fog** iterated twice. Original spec says "purple/gray" — Caelum pushed back: too purple, wants "washout of colors". Dropped the purple overlay. Then: pure-silver wash felt like "the screen is getting brighter". Solution: balance silver (0.20) with slightly heavier amoled-black (0.22) — silver desaturates, black anchors the brightness. Reads as true gray haze. Both layers pulse together.
- **Lightning** iterated three times. Original was too conservative (2–4 flashes, 80–150 ms, white). Caelum wanted "more strobe-y" and "a bit bluish" — bumped to 4–7 / 50–120 ms, added electric-blue underlay with silver-white softener on top. Still not enough: "even more strobe-y" (Caelum runs 120–360 Hz displays). Final: 3–15 flashes per strike (wide shape range), 25–70 ms flashes, 25–135 ms gaps, + three variation axes: per-strike intensity 0.55–1.0 (distant/close feel), per-flash brightness jitter 0.45–1.0, ~35% sub-burst chance after the main burst for asymmetric strike shapes. Reads like real lightning now.
- **Aurora** is the one that took real work. First try: pixel-grid curtains (5 curtains × 36 cols × 12 rows ≈ 2160 rectangles, each column displaced by a sine wave y-offset, jade rows at bottom transitioning to purple at top). Caelum: "looks tacky" — scrapped. Pivoted to **soft atmospheric wash**: 3 overlapping translucent Rectangles with QML `Gradient`s (purple→jade→transparent), each breathing at a different rhythm (4.5 / 5.5 / 6.5 s half-cycles), phase-staggered so the visual weight drifts between bands without any translation. The gradient blend breaks strict pixel-art discipline, but the wash is atmospheric (same justification as fog's translucent overlays), and a hard-banded gradient read as color stripes, not aurora. Caelum: "oooooooooooooooooooooooooooooooooooooooooooooooooh, yes, this." Signed.

**Scheduler calibration:** spec default was 5–15 min between events ("normal"); Caelum called for 30–40 min. Shifted the whole ladder: rare 60–90 min, normal 30–40 min, frequent 10–20 min. Gives a calmer baseline — weather feels like punctuation, not the dominant thing happening.

**Phase 5 closed.** All 5 renderers working, scheduler active in production, aurora night-gated. Next: Phase 6 (Cava audio reactivity).

---

## 2026-04-24 — Phase 6: Cava audio reactivity (+ visualizer bonus)

**Pipeline:**

```
PipeWire → cava (raw 8-bit binary, 32 bars, 60 fps)
        → fifo at $XDG_RUNTIME_DIR/panthersden-cava
        → Python bridge (panthersden-audio-bridge.py)
        → atomic tmp+rename to $XDG_RUNTIME_DIR/panthersden-intensity
        → QML AudioReader (XHR poll @ 30 fps)
        → intensity / peak / bars properties exposed to scene
```

Per Caelum's earlier "no C++ bridge" call, the cava-to-QML adapter is a Python sidecar (~80 LOC). Wrote intensity AND bars in one file as a single comma-separated line: `intensity,bar1,bar2,…,bar32\n` — minimizes file I/O and keeps the snapshot atomic across both consumers (Stars peak detector + Visualizer).

**Two systemd user units:** `panthersden-cava.service` runs cava (with `ExecStartPre` substituting the live UID into `cava-config.conf` because cava can't expand `$XDG_RUNTIME_DIR` itself), `panthersden-audio-bridge.service` runs the Python sidecar. Both `Restart=on-failure`, both started by `install.sh` instructions. Bridge survives cava restarts by re-opening the fifo in an outer loop.

**Stars audio reactivity:** Added an `audioPeak` boolean property to Stars.qml. Per project memory, on peaks every star briefly swaps to the 4×4 "twinkle plus" sprite instead of brightening — more visual pop without extra CPU. Edge-triggered with hysteresis in AudioReader (rise threshold 0.50, fall 0.30, hold 250 ms) so peaks fire on the leading edge of each beat and the swap returns to normal between hits. Gated by cyclePhase in main.qml — day-time peaks don't fire (stars are invisible anyway, the swap would just be wasted work).

**Two new gotchas pinned:**

1. **Plasma 6 QML XHR blocks `file://` reads by default.** The first plasmashell restart after AudioReader landed produced a flood of `XMLHttpRequest: Using GET on a local file is disabled by default. Set QML_XHR_ALLOW_FILE_READ to 1 to enable this feature.` warnings and the wallpaper had no reactivity. Fix: a systemd user drop-in at `~/.config/systemd/user/plasma-plasmashell.service.d/panthersden-qml-xhr.conf` setting `Environment=QML_XHR_ALLOW_FILE_READ=1`. install.sh now writes this file as part of the audio-bridge install path so future reinstalls don't lose reactivity. Verified the env reaches the running plasmashell process via `/proc/<pid>/environ`.

2. **Path resolution from QML.** Wanted to avoid hardcoding `/run/user/1000/...` (UID-specific). Used `StandardPaths.writableLocation(StandardPaths.RuntimeLocation)` from the `QtCore` module — returns the right `file:///run/user/<uid>` URL for the current user. Works fine in Plasma 6 wallpaper QML.

**Visualizer bonus.** Mid-phase Caelum asked for an oscilloscope-style visualizer in the floor band. Asked two clarifying questions before building (palette discipline + visualizer style); answers were "hybrid" (palette anchors with smooth interpolation between them, no true rainbow) and "mirrored bars" (both halves symmetric, the classic butterfly EQ). Built `Visualizer.qml` with 64 visual columns (32 raw bars × 2, mirrored across the vertical center: bass-at-middle, treble-at-edges). Bar color cycles through the four visible palette anchors (electric blue → jade green → royal purple → silver white → loop) over 14 s, keyed off dataIndex so mirrored columns share color and the symmetry holds at every moment. Visibility gated on a smoothed activity signal so the bar field fades out cleanly when audio stops. Caelum signed off — "Oooh yes, i like that".

**Palette flexibility note:** the visualizer is the first place we *interpolate* between palette anchors rather than only using them as discrete fills. This stays in-spirit with the strict 5-color rule (no off-palette anchors introduced) while letting the color sweep be smooth. Aurora's gradients (Phase 5) were the prior precedent for smooth color blends in atmospheric overlays.

**Phase 6 closed.** Audio reactivity end-to-end, plus the visualizer bonus. Stars + visualizer both honor the `enableAudio` kcfg toggle. Next: Phase 7 (install/uninstall/dev scripts) — install.sh has grown a lot, time to factor out a proper uninstall counterpart and a dev-reload helper.

---

## 2026-04-24 — Phase 7: install / uninstall / dev-reload scripts

**install.sh** got two upgrades: it now auto-enables and starts the cava + audio-bridge services (`systemctl --user enable --now …`, idempotent so reinstalls are no-ops if everything's already running), and it skips the enable step if `cava` isn't on PATH (so we don't leave a failing service unit enabled on a machine that hasn't installed the package). The "next steps" output dropped the manual systemctl line and added a pointer to dev-reload.sh for iteration.

**uninstall.sh** is a comprehensive cleanup: stops + disables the two audio services, removes their unit files, removes the plasmashell QML-XHR drop-in (and `rmdir`s the now-empty drop-in directory), removes the audio bridge install dir, removes the generated `~/.config/cava/panthersden.conf`, removes the runtime fifo + intensity file in `$XDG_RUNTIME_DIR`, and uninstalls the wallpaper plugin via `kpackagetool6 --remove`. Touches only the user's `$HOME` — no sudo. Explicitly leaves cava itself, the kcfg-stored wallpaper preferences, and the repo alone.

**dev-reload.sh** is a thin wrapper: install.sh, then `systemctl --user restart plasma-plasmashell.service`, plus a brief settle. Use this whenever iterating on QML — install.sh on its own deliberately doesn't touch plasmashell so end-user installs don't blink the panel unexpectedly.

**End-to-end test** (Caelum's run): inventoried pre-state (wallpaper plugin, audio bridge dir, 2 unit files, plasmashell drop-in, generated cava config, 2 runtime files, both services active). One catch caught pre-test: the manual drop-in I created earlier in Phase 6 was named `qml-xhr-file-read.conf` while install.sh writes `panthersden-qml-xhr.conf` — uninstall.sh would have orphaned the old file. Renamed it to the canonical name before the test. Then ran uninstall.sh: every file removed, every service inactive + not-found, the empty drop-in directory `rmdir`'d. Ran dev-reload.sh: every file restored, services active, intensity flowing, plasmashell auto-restored Panther's Den as the active wallpaper without a manual System Settings click. **Lesson: when you create an ad-hoc artifact mid-session, rename it to the install.sh-canonical path immediately — otherwise the uninstall path won't match.**

**Phase 7 closed.** Repo is now installable and removable cleanly via the scripts. Next: Phase 8 (README polish + screenshots + final personal-info scrub for optional public push).

---

## 2026-04-24 — Phase 8: docs + scrub + ship

**Docs.** Three new files under `docs/`:

- `architecture.md` — scene composition, z-order, the day/night cycle, the weather state machine, the full audio pipeline diagram, hot-reload reality
- `palette.md` — the 5-color palette, per-renderer anchor roles, pixel-art discipline rules, the "interpolation between anchors is in-spirit" exception (with the aurora and visualizer as precedent), the translucent overlay rule
- `known-issues.md` — every Plasma 6 / Qt 6 gotcha pinned during build (QML cache, ComponentBehavior bound, XHR file-read env var, Palette QtObject scoping, console.log not flowing, NumberAnimation `to:` sampling, stub-files-first)

`README.md` rewritten end-to-end: requirements / install / iterate / uninstall / config / aesthetic / layout / pointers to the docs. Caelum opted out of screenshots — text-only.

**Personal-info scrub.** Searched all tracked source and config files for `/home/<user>` paths, email addresses, hostnames, and machine identifiers. Result: clean. Source uses `$HOME` / `%h` / QML `StandardPaths` exclusively (see Phase 6 for the QML approach), systemd units use `%h`, the cava config has its UID substituted at service start. Author field on `metadata.json` is already pseudonymous ("BigcatOS"). The only personal-info hits are in `DEVLOG.md` and `PROGRESS.md` (~48 references to "Caelum"), which Caelum explicitly opted to leave — the GitHub username already identifies them and scrubbing the dev log to anonymous narration would read worse.

**Push.** Pushed to Caelum's GitHub via `gh repo create` + `git push` once gh CLI was authenticated. Repo is public.

**Phase 8 closed. Project shipped.** Day/night cycle, parallax clouds, ambient star flicker, random-color shooting stars, 5-event weather scheduler with the aurora wash as the signature look, cava-driven star twinkle and mirrored EQ visualizer, all install/uninstall/dev-reload tooling, and full docs. Eight phases, one workday.
