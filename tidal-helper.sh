#!/usr/bin/env bash
# tidal-helper.sh open|toggle|hide|quit|clearlog <match> <fallback-url> [debug 0|1]
#   open    focus the Tidal web app window if it's open, otherwise launch it
#   toggle  hide the window into a hidden Hyprland workspace (special:tidal),
#           or bring it back on the screen you're on. Launches it if needed.
#   hide    hide it (playback keeps going)
#   quit    close the Tidal web app window(s)
# Only windows whose *class* contains <match> are touched, so a normal browser
# window with a Tidal tab in it is never closed.
action="$1"; match="${2:-tidal}"; url="${3:-https://listen.tidal.com}"

# Optional troubleshooting log (4th argument "1" = on; off by default).
# Lives in $XDG_RUNTIME_DIR (memory, wiped at logout) and is capped at 50 KB.
LOG="${XDG_RUNTIME_DIR:-/tmp}/tidal-helper.log"
if [ "$action" = "clearlog" ]; then rm -f "$LOG"; exit 0; fi
if [ "${4:-0}" = "1" ]; then
  [ -f "$LOG" ] && [ "$(wc -c <"$LOG")" -gt 51200 ] && : >"$LOG"
  exec 2>>"$LOG"
  echo "$(date '+%H:%M:%S') $action match=$match" >&2
  for t in hyprctl jq; do command -v "$t" >/dev/null || echo "  missing: $t" >&2; done
else
  exec 2>/dev/null
fi

windows() {
  command -v hyprctl >/dev/null && command -v jq >/dev/null || return 0
  hyprctl clients -j | jq -r --arg m "$match" \
    '.[] | select((.class // "") | test($m; "i")) | .address'
}

launch() {
  local f exec_line
  for f in "$HOME"/.local/share/applications/*.desktop /usr/share/applications/*.desktop; do
    [ -f "$f" ] || continue
    if grep -qi "^Name=.*$match" "$f" || grep -qi "^Exec=.*$match" "$f"; then
      exec_line="$(sed -n 's/^Exec=//p' "$f" | head -1 | sed 's/ %[fFuUdDnNickvm]//g')"
      [ -n "$exec_line" ] && { setsid -f sh -c "$exec_line" >/dev/null 2>&1; return; }
    fi
  done
  setsid -f xdg-open "$url" >/dev/null 2>&1
}

SPECIAL="tidal"

# Hyprland 0.55+ reads dispatches as Lua (hl.dsp.*); older versions use the
# classic "dispatcher args" form. Try Lua first, fall back if it's rejected.
hdispatch() {   # hdispatch '<lua expression>' <classic dispatcher> [classic args]
  local lua="$1"; shift
  local out
  out="$(hyprctl dispatch "$lua" 2>&1)"
  if printf '%s' "$out" | grep -qiE 'error|invalid|unknown|expected'; then
    echo "  lua failed ($out), trying classic: $*" >&2
    out="$(hyprctl dispatch "$@" 2>&1)"
  fi
  echo "  $out" >&2
}

window_ws() {   # workspace name of the first Tidal window
  hyprctl clients -j | jq -r --arg m "$match" \
    '[.[] | select((.class // "") | test($m; "i"))][0].workspace.name // ""'
}
special_showing() {   # is special:tidal open on the focused monitor?
  hyprctl monitors -j | jq -e --arg s "special:$SPECIAL" \
    '.[] | select(.focused) | .specialWorkspace.name == $s' >/dev/null
}
hide_all() {
  for a in $(windows); do
    hdispatch "hl.dsp.window.move({ workspace = \"special:$SPECIAL\", follow = false, window = \"address:$a\" })" \
              movetoworkspacesilent "special:$SPECIAL,address:$a"
  done
}

case "$action" in
  toggle)
    addr="$(windows | head -1)"
    echo "  window: ${addr:-none} on $(window_ws)" >&2
    if [ -z "$addr" ]; then launch; exit 0; fi
    if [ "$(window_ws)" != "special:$SPECIAL" ]; then
      hide_all                                   # on a normal workspace: tuck it away
    else
      hdispatch "hl.dsp.workspace.toggle_special(\"$SPECIAL\")" togglespecialworkspace "$SPECIAL"   # show / hide on this screen
      special_showing && hdispatch "hl.dsp.focus({ window = \"address:$addr\" })" focuswindow "address:$addr"
    fi ;;
  hide)
    if [ "$(window_ws)" = "special:$SPECIAL" ]; then
      special_showing && hdispatch "hl.dsp.workspace.toggle_special(\"$SPECIAL\")" togglespecialworkspace "$SPECIAL"
    else
      hide_all
    fi ;;
  open)
    addr="$(windows | head -1)"
    if [ -n "$addr" ]; then hdispatch "hl.dsp.focus({ window = \"address:$addr\" })" focuswindow "address:$addr"
    else launch; fi ;;
  quit)
    for addr in $(windows); do
      hdispatch "hl.dsp.window.close({ window = \"address:$addr\" })" closewindow "address:$addr"
    done ;;
esac
exit 0
