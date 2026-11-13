# Tidal Now Playing (Omarchy plugin)

Shows the current Tidal track in the Omarchy bar. Click it for album art,
a seek bar and controls, styled with your Omarchy theme.

## Install

```sh
./install.sh
omarchy-restart-shell
```

## Use

- **Bar:** `󰝚 Title · Artist` while playing, `󰏤` when paused, a dim note
  icon when Tidal isn't running. Middle-click to play/pause.
- **Panel:** album art, title/artist/album, click the progress bar to seek,
  previous / play-pause / next. Keys: Space, ← →, Esc.
- **Show/Hide** (header button, or right-click the bar icon): tucks the Tidal
  window into a hidden Hyprland workspace (it keeps playing and takes no
  screen space) and brings it back on whichever screen you're on. If Tidal
  isn't running, it starts it.
- **Header buttons:** Show/Hide, Quit (stop & close Tidal),
  󰒓 settings, Close.
- **Long titles** slide back and forth so you can read them.
- **Visualiser:** real spectrum bars from your audio when `cava` is installed
  (`sudo pacman -S cava`); a gentle simulated animation otherwise. Runs only
  while the panel is open and music is playing.
- **HD artwork:** browsers pass on a small copy of the cover, so the panel
  looks the album up on Apple's public iTunes catalogue (artist + album name
  only, no account) and cross-fades to a sharper 700 px version (shared across all screens). Turn it off in
  settings if you'd rather nothing is looked up.
- **Open:** focuses the Tidal web app window if it's open, otherwise
  launches your Tidal launcher from Super + Space (or the fallback address).
- **Quit:** pauses playback and closes the Tidal web app window.
  Only windows whose class contains "tidal" are closed — a normal browser
  window with a Tidal tab is never closed.

## How it finds Tidal

It reads MPRIS, the standard Linux media interface that browsers and the
Tidal web app already publish — nothing extra runs in the background.
A player counts as Tidal if its name, address or artwork contains "tidal",
or if it is a browser player while a Tidal web-app window is open (Chromium
web apps report their media as "Chromium", not as Tidal).
Settings shows every player it can see (✓ = matched), and can switch to
"Any player" if you want it to follow Spotify, YouTube, etc. too.

## Uninstall

```sh
./uninstall.sh
```

## Troubleshooting

Settings → **Debug log On** records Show/Hide/Quit actions and Hyprland's
replies to `$XDG_RUNTIME_DIR/tidal-helper.log` (in memory, wiped at logout,
capped at 50 KB). It's **off by default**; switching it off deletes the log.
