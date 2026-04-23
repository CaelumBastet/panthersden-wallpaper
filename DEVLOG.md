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
