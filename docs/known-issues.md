# Known Issues / Plasma 6 + Qt 6 Gotchas

Notes for anyone hacking on the wallpaper. These were all pinned during build (see `DEVLOG.md` for the full debug timelines); landing them here so the next person doesn't have to rediscover them.

## Plasmashell caches compiled wallpaper QML in memory

Symptom: edit a `.qml` file, run `kpackagetool6 --upgrade` (or `scripts/install.sh`), re-select the wallpaper in System Settings, see no change.

`kpackagetool6 -t Plasma/Wallpaper --upgrade` writes the new files correctly (verifiable with `cat` on the installed path), but plasmashell doesn't reload an already-loaded wallpaper plugin. Re-selecting the wallpaper — even toggling to a different one and back — doesn't force a reload. The cache is in the running plasmashell process itself.

**Fix:** `systemctl --user restart plasma-plasmashell.service`. Plasma sometimes crashes ungracefully during the restart but comes back up running the new code. `scripts/dev-reload.sh` does install + restart in one shot.

## Qt 6 Component delegates lose enclosing-scope ids by default

Symptom: Repeater / ListView / Loader delegates render incorrectly — properties bound through the parent's id (`outer.someProperty`) silently evaluate to `undefined`. No QML error, no journalctl warning.

In Qt 6, `Component`-instantiated delegates do NOT bind to the enclosing document's id scope by default. References inside the delegate to ids declared in the surrounding `.qml` file silently resolve to `undefined`. The delegate still builds — context-injected things like `index` and `parent` work — but every binding through `<enclosingId>.<X>` collapses, and ternaries fall to the else branch.

This bit us hard in Phase 4: cloud Repeater delegates rendered as a single magenta tier at one y position because `layer.tier` and `layer.baseColor` came back undefined, sending every delegate to the else branch in two ternaries.

**Fix:** add `pragma ComponentBehavior: Bound` at the top of any `.qml` file whose delegates reach into the document scope. Now applied to:
- `wallpaper/contents/ui/CloudLayer.qml`
- `wallpaper/contents/ui/Weather.qml`
- `wallpaper/contents/ui/AuroraLayer.qml`
- `wallpaper/contents/ui/Visualizer.qml`

## QML XHR blocks `file://` reads by default

Symptom: a flood of `XMLHttpRequest: Using GET on a local file is disabled by default. Set QML_XHR_ALLOW_FILE_READ to 1 to enable this feature.` warnings in `journalctl --user`, plus silent feature failure (audio reactivity stays at zero).

Qt's `XMLHttpRequest` denies local-file reads unless plasmashell's environment has `QML_XHR_ALLOW_FILE_READ=1`.

**Fix:** systemd user drop-in at `~/.config/systemd/user/plasma-plasmashell.service.d/panthersden-qml-xhr.conf`:

```ini
[Service]
Environment=QML_XHR_ALLOW_FILE_READ=1
```

Then `systemctl --user daemon-reload` + `systemctl --user restart plasma-plasmashell.service`. `scripts/install.sh` writes this drop-in automatically.

## Plasma `Palette` QtObject children don't register their id in sibling id-scope

Symptom: a `Palette { id: pal }` declared as a child of `WallpaperItem` works in isolation but `pal.<color>` references from sibling components evaluate to `undefined` — colors default to white and gradients break.

Best guess: `QtObject` children of a Plasma item subtype aren't added to `data` when the parent is a `WallpaperItem`, so the id stays invisible to siblings.

**Fix:** inline the 5 palette colors as `readonly property color` declarations on the root `WallpaperItem` (mirror of `tools/palette.py`). Pass `scene: root` to subcomponents that need them, or read directly from the palette anchors at the call site. Don't reintroduce a separate `Palette` singleton without testing in the actual Plasma context first.

## `console.log` from Plasma wallpaper QML doesn't reach `journalctl`

Symptom: `console.log` calls from inside the wallpaper QML produce nothing visible in `journalctl --user -t plasmashell`.

Likely needs `QT_LOGGING_RULES="qml.debug=true"` (or similar) on the plasmashell unit; untested here. Default debug tactic in this codebase is visual:

- Bright-colored `Rectangle` elements in place of suspect `Image` / shapes
- On-screen `Text` overlays for live property values
- Tinted `Rectangle` backdrops to show element bounds

Convert one variable at a time to a literal and watch what changes.

## NumberAnimation `to:` is sampled at start

Symptom: an animation with `to: someBoundProperty` baked in a stale value (often 0) and the animation runs at the wrong duration / distance forever.

Even though the property is a binding, `NumberAnimation` sampled the `to:` value at start and held it. If the binding's source (e.g. a parent layer's width) was 0 at start, the animation behaves accordingly.

**Fix:** for animations that depend on geometry, use `running: container.width > 0` to defer start until geometry is real. For wrap-style animations, normalize: animate a 0..1 driver and compute the real position from `driver * geometry` in the bound property — that way geometry is read fresh per frame.

## Stub-files-first when wiring a controller

Symptom: black wallpaper after install (with no error popup — Plasma silently has nothing to draw if the wallpaper QML errors out). Check `journalctl --user -t plasmashell` for `Type X is not a type` errors.

When a controller QML references N subtypes (e.g. `Weather.qml` uses `RainLayer`, `SnowLayer`, `FogLayer`, `LightningLayer`, `AuroraLayer`), all N must exist at install time even if you're only implementing one of them. Missing types cause the controller to fail to register, which cascades to the consumer.

**Fix:** create one-line `Item {}` stub files for ALL referenced subtypes before wiring the controller in, even if filling them in incrementally.
