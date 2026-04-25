#!/usr/bin/env bash
# Uninstall the Panther's Den wallpaper and its audio bridge.
#
# Reverses what install.sh did:
#   - stops + disables the cava and audio-bridge user services
#   - removes the unit files and the plasmashell QML-XHR drop-in
#   - removes the audio bridge install dir
#   - removes the wallpaper plugin via kpackagetool6 (or rm -rf fallback)
#   - removes the generated cava config in ~/.config/cava/
#   - removes runtime files in $XDG_RUNTIME_DIR
#
# Does NOT touch:
#   - cava itself (system package, manage with dnf)
#   - your kcfg-stored wallpaper preferences
#   - this repo
#
# After running, you'll want to switch wallpapers in System Settings if
# Panther's Den was active, and restart plasmashell to drop the cached
# QML.
#
# This script touches only the user's $HOME — no sudo.
set -euo pipefail

PLUGIN_ID="org.bigcatos.panthersden"
DEST_PARENT="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/wallpapers"
DEST="$DEST_PARENT/$PLUGIN_ID"

AUDIO_DEST="$HOME/.local/share/panthersden-wallpaper"
SYSTEMD_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
PLASMA_DROPIN="$SYSTEMD_DEST/plasma-plasmashell.service.d"
CAVA_GENERATED_CONF="$HOME/.config/cava/panthersden.conf"
RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# ---- Audio services: stop + disable ----
for unit in panthersden-cava.service panthersden-audio-bridge.service; do
    if systemctl --user is-enabled --quiet "$unit" 2>/dev/null; then
        echo "Disabling $unit ..."
        systemctl --user disable --now "$unit" || true
    elif systemctl --user is-active --quiet "$unit" 2>/dev/null; then
        echo "Stopping $unit ..."
        systemctl --user stop "$unit" || true
    fi
done

# ---- Audio service unit files ----
for f in "$SYSTEMD_DEST/panthersden-cava.service" \
         "$SYSTEMD_DEST/panthersden-audio-bridge.service"; do
    if [[ -e "$f" ]]; then
        echo "Removing $f"
        rm -f "$f"
    fi
done

# ---- Plasmashell QML-XHR drop-in ----
if [[ -e "$PLASMA_DROPIN/panthersden-qml-xhr.conf" ]]; then
    echo "Removing $PLASMA_DROPIN/panthersden-qml-xhr.conf"
    rm -f "$PLASMA_DROPIN/panthersden-qml-xhr.conf"
    rmdir "$PLASMA_DROPIN" 2>/dev/null || true
fi

systemctl --user daemon-reload

# ---- Audio bridge install dir ----
if [[ -d "$AUDIO_DEST" ]]; then
    echo "Removing $AUDIO_DEST"
    rm -rf "$AUDIO_DEST"
fi

# ---- Generated cava config ----
if [[ -f "$CAVA_GENERATED_CONF" ]]; then
    echo "Removing $CAVA_GENERATED_CONF"
    rm -f "$CAVA_GENERATED_CONF"
    rmdir "$HOME/.config/cava" 2>/dev/null || true
fi

# ---- Runtime files (fifo + intensity snapshot) ----
for f in "$RUNTIME_DIR/panthersden-cava" "$RUNTIME_DIR/panthersden-intensity"; do
    if [[ -e "$f" ]]; then
        echo "Removing $f"
        rm -f "$f"
    fi
done

# ---- Wallpaper plugin ----
if [[ -d "$DEST" ]]; then
    if command -v kpackagetool6 >/dev/null 2>&1; then
        echo "Uninstalling $PLUGIN_ID via kpackagetool6 -t Plasma/Wallpaper --remove ..."
        kpackagetool6 -t Plasma/Wallpaper --remove "$PLUGIN_ID" || rm -rf "$DEST"
    else
        echo "Removing $DEST"
        rm -rf "$DEST"
    fi
fi

echo
echo "Uninstall complete."
echo "If Panther's Den is currently selected, switch wallpapers in"
echo "System Settings, then run:"
echo "  systemctl --user restart plasma-plasmashell.service"
