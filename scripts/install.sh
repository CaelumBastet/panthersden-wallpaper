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

echo
echo "Installed at: $DEST"
echo
echo "First-time setup:"
echo "  System Settings → Wallpaper → Wallpaper Type → Panther's Den"
echo
echo "Re-installing after edits? plasmashell caches the wallpaper QML in"
echo "memory and won't pick up changes from a re-install or re-apply alone."
echo "Force a hot reload with:"
echo "  systemctl --user restart plasma-plasmashell.service"
echo "(panel blinks for a second; running apps + windows are unaffected)"
