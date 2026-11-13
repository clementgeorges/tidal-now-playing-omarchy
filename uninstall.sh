#!/usr/bin/env bash
# Tidal Now Playing — remove the plugin (and its small settings file).
set -uo pipefail
ID="local.tidal-now-playing"
DEST="$HOME/.config/omarchy/plugins/$ID"
if command -v omarchy >/dev/null 2>&1; then
  omarchy plugin disable "$ID" 2>/dev/null || true
  omarchy plugin remove "$ID" --yes 2>/dev/null || true
fi
[ -d "$DEST" ] && rm -rf "$DEST"
rm -rf "${XDG_CONFIG_HOME:-$HOME/.config}/tidal-now-playing"
command -v omarchy-shell >/dev/null 2>&1 && omarchy-shell shell rescanPlugins 2>/dev/null || true
echo "Tidal Now Playing removed."
