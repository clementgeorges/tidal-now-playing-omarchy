import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "ArtCache.js" as ArtCache

// Tidal Now Playing — shows the current Tidal track in the bar.
// Reads the standard Linux media interface (MPRIS) that browsers and the
// Tidal web app already publish, so nothing extra runs in the background.
BarWidget {
  id: root
  moduleName: "local.tidal-now-playing"

  // ---- settings (~/.config/tidal-now-playing/config.json) ----
  readonly property string configDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/tidal-now-playing"
  property string match: "tidal"
  property string webUrl: "https://listen.tidal.com"
  property bool anyPlayer: false
  property bool hdArtwork: true
  property bool showVisualizer: true
  property bool debugLog: false
  property string pendingWrite: ""

  function applyConfig(text) {
    var raw = {}
    try { raw = text ? JSON.parse(text) : {} } catch (e) { raw = {} }
    root.match = raw.match || "tidal"
    root.webUrl = raw.webUrl || "https://listen.tidal.com"
    root.anyPlayer = raw.anyPlayer === true
    root.hdArtwork = raw.hdArtwork !== false
    root.showVisualizer = raw.showVisualizer !== false
    root.debugLog = raw.debugLog === true
  }
  function saveConfig() {
    root.pendingWrite = JSON.stringify({ match: root.match, webUrl: root.webUrl, anyPlayer: root.anyPlayer,
                                      hdArtwork: root.hdArtwork, showVisualizer: root.showVisualizer,
                                      debugLog: root.debugLog }, null, 2)
    if (writer.running) return
    writer.stdinEnabled = true
    writer.running = true
  }

  FileView {
    id: configFile
    path: root.configDir + "/config.json"
    printErrors: false
    onLoaded: root.applyConfig(configFile.text())
    onLoadFailed: root.applyConfig("")
  }
  Process {
    id: writer
    command: ["sh", "-c", "mkdir -p \"$1\" && cat > \"$1/config.json\"", "sh", root.configDir]
    stdinEnabled: true
    onStarted: { writer.write(root.pendingWrite); writer.stdinEnabled = false }
  }

  // ---- the Tidal player ----
  // Browser-based web apps (Chromium, Brave…) publish their media as the
  // *browser*, with no mention of Tidal. So besides a direct name match, a
  // browser player counts as Tidal while a Tidal web-app window is open.
  readonly property var tidalWindows: {
    var m = root.match.toLowerCase()
    return ToplevelManager.toplevels.values.filter(function(t) {
      return (String(t.appId || "") + " " + String(t.title || "")).toLowerCase().indexOf(m) !== -1
    })
  }
  readonly property bool tidalWindowOpen: root.tidalWindows.length > 0

  function haystack(p) {
    var meta = p.metadata || {}
    return [p.identity, p.desktopEntry, p.dbusName, p.trackArtUrl, meta["xesam:url"]]
      .map(function(v) { return String(v || "") }).join(" ").toLowerCase()
  }
  // Which browser engine runs the Tidal web app window (from its window class),
  // so a Chromium web app never gets confused with, say, YouTube in Firefox.
  readonly property string chromiumRe: "chrom|brave|edge|vivaldi|opera|helium"
  readonly property string firefoxRe: "firefox|zen|librewolf|waterfox|floorp"
  function familyOf(text) {
    text = String(text || "").toLowerCase()
    if (new RegExp(root.chromiumRe).test(text)) return "chromium"
    if (new RegExp(root.firefoxRe).test(text)) return "firefox"
    return ""
  }
  readonly property string tidalFamily: {
    for (var i = 0; i < root.tidalWindows.length; i++) {
      var f = root.familyOf(root.tidalWindows[i].appId)
      if (f) return f
    }
    return root.tidalWindowOpen ? "chromium" : ""   // Omarchy web apps are Chromium-based
  }

  function norm(t) { return String(t || "").toLowerCase().replace(/[^a-z0-9]+/g, " ").trim() }

  // 0 = not Tidal, higher = more certain
  function score(p) {
    if (!p) return 0
    if (root.anyPlayer) return 1
    if (root.haystack(p).indexOf(root.match.toLowerCase()) !== -1) return 3
    if (!root.tidalWindowOpen || root.familyOf(root.haystack(p)) !== root.tidalFamily) return 0
    // The web app's window title usually starts with the track name.
    var track = root.norm(p.trackTitle)
    var inTitle = track !== "" && root.tidalWindows.some(function(t) {
      var w = root.norm(String(t.title || "").split(" - ")[0])
      return w !== "" && (track.indexOf(w) === 0 || w.indexOf(track) === 0)
    })
    return inTitle ? 2 : 1
  }
  function matches(p) { return root.score(p) > 0 }

  // Best-scoring player; playing beats paused at the same score.
  readonly property var player: {
    var list = Mpris.players.values
    var best = null, bestScore = 0
    for (var i = 0; i < list.length; i++) {
      var s = root.score(list[i])
      if (s === 0) continue
      s = s * 2 + (list[i].isPlaying ? 1 : 0)
      if (s > bestScore) { best = list[i]; bestScore = s }
    }
    return best
  }
  // ---- steady track details ----
  // Between songs the browser briefly reports an empty track. Showing that
  // collapses the bar text and moves the panel, so we keep the last track's
  // details until the next one arrives (or for 2.5 s if nothing does).
  readonly property string liveTitle: root.player ? (root.player.trackTitle || "") : ""
  readonly property string liveArtist: root.player ? (root.player.trackArtist || "") : ""
  readonly property string liveAlbum: root.player ? (root.player.trackAlbum || "") : ""
  readonly property string liveArt: root.player ? (root.player.trackArtUrl || "") : ""
  property string title: ""
  property string artist: ""
  property string album: ""
  property string art: ""

  function syncTrack() {
    if (root.liveTitle !== "") {
      clearTimer.stop()
      if (root.liveTitle !== root.title) {
        // new song: take everything it has, keep old art only until its own arrives
        root.title = root.liveTitle
        root.artist = root.liveArtist
        root.album = root.liveAlbum
        if (root.liveArt !== "") root.art = root.liveArt
      } else {
        if (root.liveArtist !== "") root.artist = root.liveArtist
        if (root.liveAlbum !== "") root.album = root.liveAlbum
        if (root.liveArt !== "") root.art = root.liveArt
      }
    } else if (root.title !== "") {
      clearTimer.restart()
    }
  }
  onLiveTitleChanged: syncTrack()
  onLiveArtistChanged: syncTrack()
  onLiveAlbumChanged: syncTrack()
  onLiveArtChanged: syncTrack()
  onPlayerChanged: syncTrack()

  Timer {
    id: clearTimer
    interval: 2500
    onTriggered: { root.title = ""; root.artist = ""; root.album = ""; root.art = "" }
  }

  readonly property bool hasTrack: root.title !== ""

  // ---- artwork ----
  // Identifies the current track; changes on every new song.
  readonly property string trackKey: root.hasTrack
    ? root.artist + "|" + root.album + "|" + root.title
    : ""
  readonly property string albumKey: root.hasTrack
    ? root.artist + "|" + (root.album || root.title)
    : ""
  // The player's own cover. The track key is added so a reused temp file
  // (browsers overwrite the same file for each new cover) is read again.
  readonly property string artUrl: root.hasTrack && root.art
    ? root.art + "#" + encodeURIComponent(root.trackKey)
    : ""
  property string hdArtUrl: ""
  property string hdFor: ""

  function refreshHdArt() {
    var key = root.albumKey
    if (!root.hdArtwork || !key) { root.hdArtUrl = ""; root.hdFor = ""; return }
    if (root.hdFor === key) return
    root.hdArtUrl = ""
    root.hdFor = key
    ArtCache.lookup(key, root.artist, root.album || root.title,
      function(url) { if (root.albumKey === key) root.hdArtUrl = url })
  }
  onAlbumKeyChanged: root.refreshHdArt()
  onHdArtworkChanged: { root.hdFor = ""; root.refreshHdArt() }

  readonly property string helper: Qt.resolvedUrl("tidal-helper.sh").toString().replace("file://", "")
  // Runs tidal-helper.sh through the shell's own command runner (the way
  // Omarchy plugins are meant to run commands), falling back to execDetached.
  function runHelper(action) {
    var cmd = "bash " + Util.shellQuote(root.helper) + " " + action + " "
            + Util.shellQuote(root.match) + " " + Util.shellQuote(root.webUrl)
            + " " + (root.debugLog ? "1" : "0")
    if (root.bar && typeof root.bar.run === "function") root.bar.run(cmd)
    else Quickshell.execDetached(["sh", "-c", cmd])
  }
  function openWebApp() { root.runHelper("open") }
  // Show the Tidal window on this screen, or tuck it away (it keeps playing).
  function toggleWindow() { root.runHelper("toggle") }
  function quitTidal() {
    if (root.player && root.player.canPause) root.player.pause()
    if (root.player && root.player.canQuit) root.player.quit()
    root.runHelper("quit")
    root.close()
  }

  function barText() {
    if (!root.hasTrack) return "󰝚"
    var p = root.player
    var t = root.title + (root.artist ? " · " + root.artist : "")
    if (t.length > 34) t = t.slice(0, 33) + "…"
    return (p && !p.isPlaying ? "󰏤 " : "󰝚 ") + t
  }

  // ---- panel (loaded on first click) ----
  property bool panelWanted: false
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  function open() {
    root.panelWanted = true
    if (panelLoader.item) panelLoader.item.open()
  }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function toggle() { if (root.opened) root.close(); else root.open() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  function injectPanel() {
    if (!panelLoader.item) return
    panelLoader.item.bar = root.bar
    panelLoader.item.anchorItem = button
    panelLoader.item.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  onBarChanged: injectPanel()

  Loader {
    id: panelLoader
    active: root.panelWanted
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: { root.injectPanel(); Qt.callLater(root.injectPanel) }
  }

  // ---- bar label: [eq] Tidal │ Track title ----
  readonly property bool vertical: root.bar ? root.bar.vertical === true : false
  readonly property bool playing: root.player !== null && root.player.isPlaying
  readonly property color accent: Commons.Color.accent
  readonly property color fg: root.bar ? root.bar.barForeground : Commons.Color.foreground
  readonly property string barFont: root.bar ? root.bar.fontFamily : Style.font.family
  function shortTitle() {
    var t = root.title
    return t.length > 28 ? t.slice(0, 27) + "…" : t
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Vertical bars keep the plain glyph; horizontal bars draw the custom label below.
    text: root.vertical ? root.barText() : ""
    hasVisualContent: true
    labelVisible: root.vertical
    fixedWidth: root.vertical ? -1 : barLabel.implicitWidth + Style.spaceReal(8.5) * 2
    opacity: root.hasTrack ? 1.0 : 0.6

    Row {
      id: barLabel
      visible: !root.vertical
      anchors.centerIn: parent
      spacing: 7
      scale: button.pressScale

      // Mini equaliser — bounces while playing, rests while paused.
      Row {
        id: eq
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        height: 11
        property real t: 0
        NumberAnimation on t {
          from: 0; to: 1000; duration: 1000000; loops: Animation.Infinite
          running: root.playing && Style.duration(100) > 0
        }
        Repeater {
          model: 3
          Rectangle {
            required property int index
            anchors.bottom: parent.bottom
            width: 2
            radius: 0.5
            color: root.accent
            readonly property real rest: [0.55, 1.0, 0.75][index]
            height: root.playing
              ? eq.height * (0.35 + 0.65 * Math.abs(Math.sin(eq.t * (5 + index * 1.7) + index)))
              : eq.height * rest
          }
        }
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: "Tidal"
        color: root.accent
        font.family: root.barFont
        font.pixelSize: Style.font.body
        font.bold: true
      }
      Rectangle {
        visible: root.hasTrack
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: 12
        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.3)
      }
      Text {
        visible: root.hasTrack
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.shortTitle()
        color: root.fg
        opacity: root.playing ? 1 : 0.6
        font.family: root.barFont
        font.pixelSize: Style.font.body
      }
    }
    tooltipText: root.hasTrack
      ? root.title + (root.artist ? " — " + root.artist : "") + " · middle-click play/pause · right-click show/hide Tidal"
      : "Tidal — nothing playing. Right-click to open Tidal"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.toggle()
      else if (buttonCode === Qt.MiddleButton && root.player && root.player.canTogglePlaying) root.player.togglePlaying()
      else if (buttonCode === Qt.RightButton) root.toggleWindow()
    }
  }
}
