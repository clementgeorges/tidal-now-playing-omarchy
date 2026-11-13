import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "local.tidal-now-playing"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property bool showSettings: false

  readonly property var host: root.hostWidget
  readonly property var player: root.host ? root.host.player : null
  readonly property bool hasTrack: root.host ? root.host.hasTrack : false

  property QtObject theme: QtObject {
    readonly property color fg: root.barForeground
    readonly property color bgRaw: root.bar ? root.bar.background : "#1a1b26"
    readonly property color bg: Qt.rgba(bgRaw.r, bgRaw.g, bgRaw.b, 1)
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, 0.22)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.10)
    readonly property color field: Qt.rgba(fg.r, fg.g, fg.b, 0.06)
    readonly property color muted: Qt.rgba(fg.r, fg.g, fg.b, 0.62)
    readonly property string font: root.bar ? root.bar.fontFamily : Style.font.family
    readonly property int body: Style.font.subtitle
    readonly property int small: Math.max(10, Style.font.subtitle - 2)
    readonly property int big: Style.font.subtitle + 4
    readonly property int radius: 4
  }

  function open() { root.controller.show() }
  function close() { root.controller.hide() }
  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
    return false
  }

  function mmss(sec) {
    sec = Math.max(0, Math.floor(sec || 0))
    var m = Math.floor(sec / 60), s = sec % 60
    return m + ":" + (s < 10 ? "0" : "") + s
  }

  // MPRIS position isn't pushed to us; ask for it every second while open and playing.
  Timer {
    interval: 1000
    repeat: true
    running: root.opened && root.player !== null && root.player.isPlaying
    onTriggered: root.player.positionChanged()
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      Keys.onSpacePressed: if (root.player && root.player.canTogglePlaying) root.player.togglePlaying()
      Keys.onLeftPressed: if (root.player && root.player.canGoPrevious) root.player.previous()
      Keys.onRightPressed: if (root.player && root.player.canGoNext) root.player.next()

      Column {
        id: content
        width: parent.width
        spacing: Style.space(10)

        // ---- header: everything small and on top ----
        RowLayout {
          width: parent.width
          spacing: 5
          Text {
            Layout.fillWidth: true
            text: "Tidal"
            color: root.theme.fg
            font.family: root.theme.font
            font.pixelSize: root.theme.big
            font.bold: true
          }
          Chip { theme: root.theme; text: "Show/Hide"; onClicked: { root.host.toggleWindow(); root.close() } }
          Chip { theme: root.theme; text: "Quit"; enabled: root.player !== null; onClicked: root.host.quitTidal() }
          Chip { theme: root.theme; text: "󰒓"; selected: root.showSettings; onClicked: root.showSettings = !root.showSettings }
          Chip { theme: root.theme; text: "Close"; onClicked: root.close() }
        }

        // ---- now playing ----
        Column {
          width: parent.width
          spacing: 10
          visible: !root.showSettings

          // Album art (square, full panel width). Shows the player's artwork
          // straight away, then cross-fades to a high-resolution copy if one is found.
          Rectangle {
            width: parent.width
            height: width
            radius: root.theme.radius
            color: root.theme.field
            border.width: 1
            border.color: root.theme.line
            clip: true

            Image {
              id: art
              anchors.fill: parent
              anchors.margins: 1
              source: root.host ? root.host.artUrl : ""
              cache: false
              sourceSize: Qt.size(720, 720)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              smooth: true
              mipmap: true
              opacity: status === Image.Ready ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Image {
              id: hdArt
              anchors.fill: parent
              anchors.margins: 1
              source: root.host ? root.host.hdArtUrl : ""
              sourceSize: Qt.size(720, 720)
              fillMode: Image.PreserveAspectCrop
              asynchronous: true
              smooth: true
              mipmap: true
              opacity: status === Image.Ready && source.toString() !== "" ? 1 : 0
              Behavior on opacity { NumberAnimation { duration: 450 } }
            }
            Text {
              anchors.centerIn: parent
              visible: art.status !== Image.Ready && hdArt.status !== Image.Ready
              text: "󰝚"
              color: root.theme.muted
              font.family: root.theme.font
              font.pixelSize: parent.width / 4
            }
          }

          // Spectrum visualiser
          Visualizer {
            width: parent.width
            height: 34
            color: root.theme.fg
            active: root.opened && root.player !== null && root.player.isPlaying && root.host && root.host.showVisualizer
            visible: root.host ? root.host.showVisualizer : true
          }

          // Title / artist / album — long text slides so you can read it all
          Column {
            width: parent.width
            spacing: 2
            Marquee {
              width: parent.width
              text: root.hasTrack ? root.host.title : "Nothing playing"
              color: root.theme.fg
              edgeColor: root.theme.bg
              font.family: root.theme.font
              font.pixelSize: root.theme.big
              font.bold: true
              running: root.opened
            }
            Marquee {
              width: parent.width
              visible: text !== ""
              text: root.hasTrack ? root.host.artist : "Open Tidal and start a track."
              color: root.theme.fg
              edgeColor: root.theme.bg
              font.family: root.theme.font
              font.pixelSize: root.theme.body
              running: root.opened
            }
            Marquee {
              width: parent.width
              visible: text !== ""
              text: root.hasTrack ? root.host.album : ""
              color: root.theme.muted
              edgeColor: root.theme.bg
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              running: root.opened
            }
          }

          // Progress — click to seek
          Column {
            width: parent.width
            spacing: 4
            visible: root.hasTrack && root.player !== null && root.player.length > 0

            Item {
              width: parent.width
              height: 14
              Rectangle {
                id: track
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: 2
                color: root.theme.line
                Rectangle {
                  width: root.player && root.player.length > 0
                    ? Math.min(1, root.player.position / root.player.length) * parent.width : 0
                  height: parent.height
                  radius: 2
                  color: root.theme.fg
                }
              }
              MouseArea {
                anchors.fill: parent
                enabled: root.player !== null && root.player.canSeek
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: function(mouse) {
                  root.player.position = Math.max(0, Math.min(1, mouse.x / width)) * root.player.length
                }
              }
            }
            RowLayout {
              width: parent.width
              Text {
                text: root.player ? root.mmss(root.player.position) : ""
                color: root.theme.muted; font.family: root.theme.font; font.pixelSize: root.theme.small
              }
              Item { Layout.fillWidth: true }
              Text {
                text: root.player ? root.mmss(root.player.length) : ""
                color: root.theme.muted; font.family: root.theme.font; font.pixelSize: root.theme.small
              }
            }
          }

          // Controls
          RowLayout {
            width: parent.width
            spacing: 8
            visible: root.player !== null
            Chip {
              theme: root.theme; Layout.fillWidth: true; Layout.preferredWidth: 1; large: true
              text: "󰒮"
              enabled: root.player !== null && root.player.canGoPrevious
              onClicked: root.player.previous()
            }
            Chip {
              theme: root.theme; Layout.fillWidth: true; Layout.preferredWidth: 1; primary: true
              text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
              enabled: root.player !== null && root.player.canTogglePlaying
              onClicked: root.player.togglePlaying()
            }
            Chip {
              theme: root.theme; Layout.fillWidth: true; Layout.preferredWidth: 1; large: true
              text: "󰒭"
              enabled: root.player !== null && root.player.canGoNext
              onClicked: root.player.next()
            }
          }

          Text {
            width: parent.width
            text: "Space play/pause · ← → skip · Esc close"
            wrapMode: Text.WordWrap
            color: root.theme.muted
            font.family: root.theme.font
            font.pixelSize: root.theme.small
            horizontalAlignment: Text.AlignHCenter
          }
        }

        // ---- settings ----
        Column {
          width: parent.width
          spacing: 8
          visible: root.showSettings

          Field {
            id: matchField
            theme: root.theme
            width: parent.width
            label: "Match players and windows containing"
            text: root.host ? root.host.match : "tidal"
          }
          Field {
            id: urlField
            theme: root.theme
            width: parent.width
            label: "Fallback web address"
            text: root.host ? root.host.webUrl : ""
          }
          Row {
            spacing: 6
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "Show"
              color: root.theme.muted
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              rightPadding: 4
            }
            Chip { theme: root.theme; text: "Tidal only"; selected: root.host && !root.host.anyPlayer; onClicked: { root.host.anyPlayer = false; root.host.saveConfig() } }
            Chip { theme: root.theme; text: "Any player"; selected: root.host && root.host.anyPlayer; onClicked: { root.host.anyPlayer = true; root.host.saveConfig() } }
          }
          Row {
            spacing: 6
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "HD artwork"
              color: root.theme.muted
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              rightPadding: 4
            }
            Chip { theme: root.theme; text: "On"; selected: root.host && root.host.hdArtwork; onClicked: { root.host.hdArtwork = true; root.host.saveConfig() } }
            Chip { theme: root.theme; text: "Off"; selected: root.host && !root.host.hdArtwork; onClicked: { root.host.hdArtwork = false; root.host.saveConfig() } }
          }
          Row {
            spacing: 6
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "Debug log"
              color: root.theme.muted
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              rightPadding: 4
            }
            Chip { theme: root.theme; text: "On"; selected: root.host && root.host.debugLog; onClicked: { root.host.debugLog = true; root.host.saveConfig() } }
            Chip { theme: root.theme; text: "Off"; selected: root.host && !root.host.debugLog; onClicked: { root.host.debugLog = false; root.host.saveConfig(); root.host.runHelper("clearlog") } }
          }
          Row {
            spacing: 6
            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: "Visualiser"
              color: root.theme.muted
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              rightPadding: 4
            }
            Chip { theme: root.theme; text: "On"; selected: root.host && root.host.showVisualizer; onClicked: { root.host.showVisualizer = true; root.host.saveConfig() } }
            Chip { theme: root.theme; text: "Off"; selected: root.host && !root.host.showVisualizer; onClicked: { root.host.showVisualizer = false; root.host.saveConfig() } }
          }
          Chip {
            theme: root.theme
            width: parent.width
            primary: true
            text: "Save"
            onClicked: {
              root.host.match = matchField.text.trim() || "tidal"
              root.host.webUrl = urlField.text.trim() || "https://listen.tidal.com"
              root.host.saveConfig()
              root.showSettings = false
            }
          }

          Text {
            width: parent.width
            text: root.host && root.host.tidalWindowOpen ? "Tidal window: open" : "Tidal window: not found"
            color: root.theme.fg
            font.family: root.theme.font
            font.pixelSize: root.theme.small
          }
          Text {
            width: parent.width
            text: "Players seen right now" + (Mpris.players.values.length === 0 ? ": none" : ":")
            color: root.theme.muted
            font.family: root.theme.font
            font.pixelSize: root.theme.small
          }
          Repeater {
            model: Mpris.players.values
            delegate: Text {
              required property var modelData
              width: content.width
              text: (root.host && root.host.player === modelData ? "✓ " : "· ")
                    + (modelData.identity || modelData.dbusName || "player")
                    + (modelData.trackTitle ? " — " + modelData.trackTitle : "")
              color: root.theme.fg
              font.family: root.theme.font
              font.pixelSize: root.theme.small
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }
}
