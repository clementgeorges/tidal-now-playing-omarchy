# Tidal Now Playing (Omarchy plugin)

Shows the current Tidal track in the Omarchy bar. Click it for album art,
a seek bar and controls, styled with your Omarchy theme.

## Install

```sh
./install.sh
omarchy-restart-shell
```

## Use

- **Bar:** an accent equaliser and **Tidal**, then the track title. The
  equaliser moves while playing and rests when paused. Left-click opens the
  panel, middle-click plays/pauses, right-click shows/hides the Tidal window.
- **Panel:** album art beside the title/artist/album, previous / play-pause /
  next, and a progress bar you can click to seek. Keys: Space, ← →, Esc.
- **Header:** 󰐥 quit (click once for "Quit?", again to confirm) and
  󰢻 settings.
- **Show/Hide** (right-click the bar widget): tucks the Tidal window into a
  hidden Hyprland workspace (it keeps playing and takes no screen space) and
  brings it back on whichever screen you're on. If Tidal isn't running, it
  starts it.
- **Long titles** slide back and forth so you can read them.
- **Visualiser** (off by default, turn on in settings): real spectrum bars
  from your audio when `cava` is installed (`sudo pacman -S cava`); a gentle
  simulated animation otherwise. Runs only while the panel is open and music
  is playing.
- **HD artwork:** browsers pass on a small copy of the cover, so the panel
  looks the album up on Apple's public iTunes catalogue (artist + album name
  only, no account) and cross-fades to a sharper 700 px version, marked with
  an HD badge. Turn it off in settings if you'd rather nothing is looked up.
- **Quit:** pauses playback and closes the Tidal web app window.
  Only windows whose class contains "tidal" are closed — a normal browser
  window with a Tidal tab is never closed.

Colours come from your Omarchy theme and follow theme changes live.
See [CHANGELOG.md](CHANGELOG.md) for what changed in each version.

## How it finds Tidal

It reads MPRIS, the standard Linux media interface that browsers and the
Tidal web app already publish — nothing extra runs in the background.
A player counts as Tidal if its name, address or artwork contains "tidal",
or if it is a browser player while a Tidal web-app window is open (Chromium
web apps report their media as "Chromium", not as Tidal).
The settings footer shows which player is matched, and Player Scope can be
switched to "Any player" if you want it to follow Spotify, YouTube, etc. too.

## Uninstall

```sh
./uninstall.sh
```

## Troubleshooting

Settings → **Debug Logging ON** records Show/Hide/Quit actions and Hyprland's
replies to `$XDG_RUNTIME_DIR/tidal-helper.log` (in memory, wiped at logout,
capped at 50 KB). It's **off by default**; switching it off deletes the log.
