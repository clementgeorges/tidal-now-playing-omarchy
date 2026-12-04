# Changelog

## 1.5.0 — 2026-12-04

UI redesign. Everything still takes its colours from the active Omarchy theme
(foreground, background, accent and urgent), so it follows theme changes live.

### Bar
- New label: a small three-bar equaliser and **Tidal** in the theme accent,
  a thin divider, then the track title.
- The equaliser bounces while playing and rests when paused; the title dims
  when paused.
- Vertical bars keep the previous single-glyph label.

### Player panel
- New header: drawn Tidal logo, smaller bold "Tidal" title, outlined power and
  settings icons (borderless until hovered).
- Album art moved beside the track details (112 px) instead of filling the
  panel width; an **HD** badge shows once the high-res cover has loaded.
- Title, artist (in accent) and album sit beside the art, with the
  prev / play-pause / next controls aligned to the bottom of the cover.
- 2 px accent progress bar (still click-to-seek) with times underneath.
- Tighter layout: less panel padding, smaller vertical gaps, wider panel.
- Square corners throughout (buttons, art, badges, inputs, visualiser bars).
- **Quit confirmation:** the power button turns into a red "Quit?" button;
  click again within ~3.5 s to quit, otherwise it reverts.
- Removed the Show/Hide and Close header buttons and the keyboard-hint line.
  Right-click on the bar still shows/hides Tidal; Space, ← → and Esc still work.

### Settings
- "Settings" badge in the header; the gear is highlighted while open.
- Window match and fallback URL fields side by side with small uppercase labels.
- Player scope as a segmented switch: **Tidal only** / **Any player**.
- HD Artwork, Audio Visualiser and Debug Logging are now cards with a title,
  description and an ON/OFF box.
- Footer shows a status square with the matched player and current track,
  plus a **Save** button.
- Removed the "players seen right now" debug list.

### Other
- The audio visualiser is now **off by default** (existing saved settings are
  kept). When on, it shows as accent-coloured bars above the progress bar.
- New files: `TidalLogo.qml`, `ToggleRow.qml`.
- `Chip.qml` gained `danger`, `flat`, `bold` and `icon` styles; `Field.qml`
  uses accent focus borders and uppercase captions.

## 1.4.3

Previous release.
