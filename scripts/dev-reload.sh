#!/usr/bin/env bash
# Dev iteration helper: reinstall the wallpaper and force a plasmashell
# restart so the new QML / drop-in / audio bridge changes take effect
# immediately. Plasma caches compiled wallpaper QML in memory and won't
# pick up a re-install or even a re-apply alone — only a plasmashell
# restart flushes that cache.
#
# Use this whenever you're iterating on QML in the repo. For one-off
# end-user installs, scripts/install.sh is the entry point (it leaves
# plasmashell alone so it doesn't blink unless asked).
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "$HERE/install.sh"

echo
echo "Restarting plasmashell ..."
systemctl --user restart plasma-plasmashell.service

# Brief settle so a follow-up `journalctl --user` shows the post-restart state.
sleep 2
echo "Done. plasmashell is $(systemctl --user is-active plasma-plasmashell.service)."
