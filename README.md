# Panther's Den Wallpaper

A custom animated wallpaper for **KDE Plasma 6** (Wayland), part of the Panther's Den / BigcatOS aesthetic family. Pixel-art vaporwave with:

- Day / night cycle (configurable, default 30 min full loop)
- Three-layer parallax pixel cloud field
- Deterministic star field with ambient flicker
- Random-color shooting stars on night phases
- Five weather events (rain, snow, fog, lightning, aurora) on a configurable scheduler
- Audio-reactive star twinkle and a mirrored EQ visualizer driven by [Cava](https://github.com/karlstav/cava)
- Strict 5-color palette held throughout

Targets Plasma 6 / Wayland only — no Plasma 5 / X11 code paths.

## Requirements

| | |
|---|---|
| OS | A Plasma 6 / Wayland Linux distro (developed on Fedora KDE Spin) |
| Plasma | 6.x |
| Audio | PipeWire (with `pipewire-pulse` for the cava bridge) |
| Python | 3.x + Pillow (only for regenerating sprites; not needed at runtime) |
| Cava | Optional — wallpaper degrades gracefully if absent or stopped |

## Install

From a checkout of this repo:

```sh
scripts/install.sh
```

Then in **System Settings → Wallpaper**, set Wallpaper Type to **Panther's Den**, and restart plasmashell so it picks up the new QML and the systemd drop-in:

```sh
systemctl --user restart plasma-plasmashell.service
```

`install.sh` is idempotent: it installs the wallpaper plugin via `kpackagetool6`, drops the audio bridge into `~/.local/share/panthersden-wallpaper/`, installs and enables the cava + audio-bridge user services, and writes a plasmashell systemd drop-in setting `QML_XHR_ALLOW_FILE_READ=1` (the wallpaper polls the audio bridge via local-file XHR; Plasma blocks that by default).

For audio reactivity, install cava first (e.g. `sudo dnf install cava` on Fedora). The script skips enabling the audio services if cava isn't on PATH.

## Iterating on the wallpaper

```sh
scripts/dev-reload.sh   # install.sh + plasmashell restart in one shot
```

Plasma caches compiled wallpaper QML in memory and won't pick up edits from a re-install or even a re-apply alone. `dev-reload.sh` is the only reliable way to flush the cache. Use it after any change under `wallpaper/contents/ui/`.

## Uninstall

```sh
scripts/uninstall.sh
```

Stops + disables the audio services, removes their unit files and the plasmashell drop-in, removes the audio bridge install dir and the generated cava config, removes runtime files in `$XDG_RUNTIME_DIR`, and uninstalls the wallpaper plugin via `kpackagetool6 --remove`. Touches only `$HOME` — no sudo.

Switch to a different wallpaper in System Settings before uninstalling, then restart plasmashell.

## Configuration

Per-wallpaper settings (set per-screen in **System Settings → Wallpaper** once a config UI ships, or edit `kcfg` storage in the meantime):

| Key | Default | Notes |
|---|---|---|
| `cycleDurationSeconds` | `1800` (30 min) | Length of one full day/night cycle. Range 300 (5 min) to 86400 (24 h). |
| `enableAudio` | `true` | Toggle for cava-driven star twinkle + visualizer. |
| `weatherFrequency` | `normal` | `off` / `rare` (60–90 min) / `normal` (30–40 min) / `frequent` (10–20 min) gap between weather events. |
| `debugForceWeather` | `""` | Force a single weather event continuously: `rain` / `snow` / `fog` / `lightning` / `aurora`. |
| `debugForcePhase` | `""` | Pin the cycle to a phase: `night` / `dawn` / `day` / `dusk`. |

## Aesthetic

Strict 5-color palette:

| Color          | Hex       | Role                                                  |
|----------------|-----------|-------------------------------------------------------|
| AMOLED Black   | `#000000` | Deep sky top, floor band, sprite shadows              |
| Electric Blue  | `#00B4D8` | Lower sky, lightning underlay, visualizer cycle       |
| Silver White   | `#E5E5E5` | Stars, cloud highlights, fog wash, lightning softener |
| Jade Green     | `#00E5A0` | Aurora primary, horizon band, visualizer cycle        |
| Royal Purple   | `#7B2FBE` | Aurora secondary, cloud bodies, lightning pre-tint    |

Pixel-art discipline: nearest-neighbor scaling only (`smooth: false` everywhere), integer pixel coordinates, no blur or glow effects on sprites, palette-locked anchors. Atmospheric overlays (fog, aurora wash) use translucent palette colors and smooth gradients between palette anchors — see [`docs/palette.md`](docs/palette.md) for the in-spirit interpretation.

## Layout

```
.
├── wallpaper/           # The Plasma wallpaper plugin (kpackage)
│   ├── metadata.json
│   └── contents/
│       ├── ui/           # All QML
│       ├── images/       # Generated pixel-art sprites
│       └── config/       # kcfg
├── tools/               # Asset generation (Python + Pillow) + cava config + audio bridge
├── systemd/             # User unit files for cava + audio bridge
├── scripts/             # install / uninstall / dev-reload
└── docs/                # Architecture, palette, known issues
```

See [`docs/architecture.md`](docs/architecture.md) for the QML / audio-bridge architecture and [`docs/known-issues.md`](docs/known-issues.md) for Plasma 6 / Qt 6 gotchas worth knowing if you're hacking on the wallpaper.

## License

GPLv3 — see [`LICENSE`](LICENSE).
