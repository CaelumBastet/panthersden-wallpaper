# Panther's Den Wallpaper

A custom animated wallpaper for KDE Plasma 6 (Wayland), part of the **Panther's Den / BigcatOS** aesthetic family. Pixel-art vaporwave with a CRT-sky day/night cycle, parallax pixel clouds, weather events (rain, snow, fog, lightning, aurora), a scrolling neon grid floor, and audio-reactive star twinkle driven by [Cava](https://github.com/karlstav/cava).

> Status: **early development.** See [`PROGRESS.md`](PROGRESS.md) for the live phase checklist and [`DEVLOG.md`](DEVLOG.md) for build notes.

## Target environment

- Fedora 43 KDE Spin (or equivalent Plasma 6 / Wayland distro)
- KDE Plasma 6, Wayland session
- PipeWire audio
- Python 3 + Pillow (asset generation)
- Cava (audio reactivity, optional — wallpaper degrades gracefully without it)

## Aesthetic

Strict 5-color palette:

| Color          | Hex       | Role                                          |
|----------------|-----------|-----------------------------------------------|
| AMOLED Black   | `#000000` | deep sky top, window bg, icon shadows         |
| Electric Blue  | `#00B4D8` | lower sky, grid floor, highlights             |
| Silver White   | `#E5E5E5` | stars, text, outlines                         |
| Jade Green     | `#00E5A0` | aurora primary, UI accents                    |
| Royal Purple   | `#7B2FBE` | aurora secondary, clouds, decorative accents  |

Pixel-art discipline: nearest-neighbor scaling only, integer pixel coordinates, no blur or glow, palette-locked.

## Install

> Install scripts and packaging will land in Phase 7. See `PROGRESS.md`.

## License

GPLv3 — see [`LICENSE`](LICENSE).
