#!/usr/bin/env bash
# Install the Panther's Den wallpaper into the user's Plasma wallpaper directory.
#
# Idempotent: safe to re-run after edits. Uses kpackagetool6 if available
# (proper Plasma plugin install/upgrade) and falls back to a plain copy.
#
# This script touches only the user's $XDG_DATA_HOME — no sudo.
set -euo pipefail

PLUGIN_ID="org.bigcatos.panthersden"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$HERE/.." && pwd)"
SRC="$REPO_ROOT/wallpaper"
DEST_PARENT="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers"
DEST="$DEST_PARENT/$PLUGIN_ID"

if [[ ! -f "$SRC/metadata.json" ]]; then
    echo "error: expected $SRC/metadata.json — run from a checked-out repo." >&2
    exit 1
fi

mkdir -p "$DEST_PARENT"

if command -v kpackagetool6 >/dev/null 2>&1; then
    if [[ -d "$DEST" ]]; then
        echo "Upgrading $PLUGIN_ID via kpackagetool6 -t Plasma/Wallpaper --upgrade ..."
        kpackagetool6 -t Plasma/Wallpaper --upgrade "$SRC"
    else
        echo "Installing $PLUGIN_ID via kpackagetool6 -t Plasma/Wallpaper --install ..."
        kpackagetool6 -t Plasma/Wallpaper --install "$SRC"
    fi
else
    echo "kpackagetool6 not found — falling back to plain copy."
    rm -rf "$DEST"
    mkdir -p "$DEST"
    cp -r "$SRC/metadata.json" "$SRC/contents" "$DEST/"
fi

echo "Installed at: $DEST"

# ----- Phase 6: audio bridge (cava + python sidecar + systemd units) -----

AUDIO_DEST="$HOME/.local/share/panthersden-wallpaper"
SYSTEMD_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"

if [[ -f "$REPO_ROOT/tools/panthersden-audio-bridge.py" ]]; then
    mkdir -p "$AUDIO_DEST" "$SYSTEMD_DEST"
    install -m 0755 "$REPO_ROOT/tools/panthersden-audio-bridge.py" "$AUDIO_DEST/"
    install -m 0644 "$REPO_ROOT/tools/cava-config.conf"            "$AUDIO_DEST/"
    install -m 0644 "$REPO_ROOT/systemd/panthersden-cava.service"         "$SYSTEMD_DEST/"
    install -m 0644 "$REPO_ROOT/systemd/panthersden-audio-bridge.service" "$SYSTEMD_DEST/"

    # Plasmashell drop-in: QML XMLHttpRequest blocks local file reads by
    # default. AudioReader polls the bridge's intensity file via XHR, so
    # plasmashell needs QML_XHR_ALLOW_FILE_READ=1 in its environment.
    PLASMA_DROPIN="$SYSTEMD_DEST/plasma-plasmashell.service.d"
    mkdir -p "$PLASMA_DROPIN"
    cat > "$PLASMA_DROPIN/panthersden-qml-xhr.conf" <<'DROPIN'
# Allow QML XMLHttpRequest to read local files (Panther's Den wallpaper
# audio bridge polls $XDG_RUNTIME_DIR/panthersden-intensity via XHR).
[Service]
Environment=QML_XHR_ALLOW_FILE_READ=1
DROPIN

    systemctl --user daemon-reload
    echo "Audio bridge installed at: $AUDIO_DEST"
    echo "Systemd units installed at: $SYSTEMD_DEST"
    echo "Plasmashell drop-in:        $PLASMA_DROPIN/panthersden-qml-xhr.conf"

    # Enable + start the audio services. Idempotent — safe on reinstalls
    # (does nothing if already enabled and running). Skipped if cava
    # itself isn't on PATH so we don't leave a failing service enabled.
    if command -v cava >/dev/null 2>&1; then
        systemctl --user enable --now panthersden-cava.service panthersden-audio-bridge.service
        echo "Audio services enabled and running."
    else
        echo
        echo "warning: cava not found on PATH — install it (e.g. 'sudo dnf install cava')"
        echo "         then run: systemctl --user enable --now panthersden-cava.service panthersden-audio-bridge.service"
    fi
fi

echo
echo "Next steps:"
echo "  1. System Settings → Wallpaper → Wallpaper Type → Panther's Den"
echo "  2. Restart plasmashell to pick up the QML and the XHR drop-in:"
echo "       systemctl --user restart plasma-plasmashell.service"
echo "     (panel blinks for a second; running apps + windows are unaffected)"
echo
echo "For repeated dev iteration, use scripts/dev-reload.sh — it reinstalls"
echo "and restarts plasmashell in one shot."
