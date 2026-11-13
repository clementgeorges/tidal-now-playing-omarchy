#!/usr/bin/env bash
# Tidal Now Playing — install into Omarchy 4 (Quattro) as a bar-widget plugin.
set -euo pipefail
ID="local.tidal-now-playing"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="$HOME/.config/omarchy/plugins/$ID"

command -v omarchy >/dev/null 2>&1 && command -v omarchy-shell >/dev/null 2>&1 || {
  echo "This needs Omarchy 4 (Quattro)." >&2; exit 1; }

# Remove the earlier install that used the old id
OLD="superseed.tidal"
if [ -d "$HOME/.config/omarchy/plugins/$OLD" ]; then
  echo "Removing the previous version ($OLD)"
  omarchy plugin disable "$OLD" 2>/dev/null || true
  omarchy plugin remove "$OLD" --yes 2>/dev/null || true
  rm -rf "$HOME/.config/omarchy/plugins/$OLD"
fi
OLD_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/superseed-tidal"
NEW_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/tidal-now-playing"
if [ -d "$OLD_CFG" ] && [ ! -d "$NEW_CFG" ]; then mv "$OLD_CFG" "$NEW_CFG"; else rm -rf "$OLD_CFG"; fi

echo "Installing Tidal Now Playing to $DEST"
rm -rf "$DEST"; mkdir -p "$DEST"
cp "$SRC"/manifest.json "$SRC"/*.qml "$SRC"/*.js "$SRC"/tidal-helper.sh "$SRC"/cava.conf "$SRC"/uninstall.sh "$DEST"/
[ -f "$SRC/README.md" ] && cp "$SRC/README.md" "$DEST"/
chmod +x "$DEST/tidal-helper.sh"

omarchy plugin validate "$DEST"
omarchy-shell shell rescanPlugins
omarchy plugin enable "$ID"
omarchy bar move "$ID" --section right || true

echo
echo "Done. Restart the shell to load it:  omarchy-restart-shell"
