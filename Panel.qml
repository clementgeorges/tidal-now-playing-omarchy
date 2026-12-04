import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Mpris
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Panel {
  id: root
  moduleName: "local.tidal-now-playing"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property bool showSettings: false
  property bool confirmQuit: false

  readonly property var host: root.hostWidget
  readonly property var player: root.host ? root.host.player : null
  readonly property bool hasTrack: root.host ? root.host.hasTrack : false
  readonly property bool hdShown: hdArtImg.status === Image.Ready && hdArtImg.source.toString() !== ""

  // Every colour derives from the live Omarchy theme, so it follows theme changes.
  property QtObject theme: QtObject {
    readonly property color fg: root.barForeground
    readonly property color bgRaw: root.bar ? root.bar.background : Commons.Color.background
    readonly property color bg: Qt.rgba(bgRaw.r, bgRaw.g, bgRaw.b, 1)
    readonly property color accent: Commons.Color.accent
    readonly property color urgent: Commons.Color.urgent
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.16)
    readonly property color line: Qt.rgba(fg.r, fg.g, fg.b, 0.16)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.08)
    readonly property color field: Qt.rgba(fg.r, fg.g, fg.b, 0.04)
    readonly property color muted: Qt.rgba(fg.r, fg.g, fg.b, 0.62)
    readonly property color subtle: Qt.rgba(accent.r, accent.g, accent.b, 0.72)
    readonly property string font: root.bar ? root.bar.fontFamily : Style.font.family
    readonly property int body: Style.font.subtitle
    readonly property int small: Math.max(10, Style.font.subtitle - 2)
    readonly property int big: Style.font.subtitle + 3
    readonly property int radius: 0
  }

  function open() { root.controller.show() }
  function close() { root.confirmQuit = false; root.controller.hide() }
  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.hostWidget || root, direction)
    return false
  }
  onOpenedChanged: if (!root.opened) { root.confirmQuit = false; root.showSettings = false }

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
  // "Quit?" reverts if not confirmed.
  Timer {
    id: quitTimeout
    interval: 3500
    running: root.confirmQuit
    onTriggered: root.confirmQuit = false
  }

  component Divider: Rectangle {
    width: parent ? parent.width : 0
    height: 1
    color: root.theme.line
  }
  component PlainText: Text {
    textFormat: Text.PlainText
    color: root.theme.fg
    font.family: root.theme.font
    font.pixelSize: root.theme.body
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    padding: Math.round(Style.spacing.popupPadding * 0.6)
    contentWidth: panel.fittedContentWidth(Style.space(384))
    contentHeight: panel.fittedContentHeight(content.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      Keys.onSpacePressed: if (!root.showSettings && root.player && root.player.canTogglePlaying) root.player.togglePlaying()
      Keys.onLeftPressed: if (!root.showSettings && root.player && root.player.canGoPrevious) root.player.previous()
      Keys.onRightPressed: if (!root.showSettings && root.player && root.player.canGoNext) root.player.next()

      Column {
        id: content
        width: parent.width
        spacing: 9

        // ---- header ----
        RowLayout {
          width: parent.width
          spacing: 8
          TidalLogo {
            Layout.preferredWidth: 15
            Layout.preferredHeight: 10
            Layout.alignment: Qt.AlignVCenter
            color: root.theme.accent
          }
          PlainText {
            text: "Tidal"
            font.pixelSize: root.theme.body
            font.bold: true
          }
          Rectangle {
            visible: root.showSettings
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: badge.implicitWidth + 12
            implicitHeight: badge.implicitHeight + 4
            radius: 0
            color: root.theme.accentSoft
            PlainText {
              id: badge
              anchors.centerIn: parent
              text: "Settings"
              color: root.theme.accent
              font.pixelSize: root.theme.small
            }
          }
          Item { Layout.fillWidth: true }
          Chip {
            theme: root.theme
            flat: !root.confirmQuit
            danger: root.confirmQuit
            icon: !root.confirmQuit
            bold: root.confirmQuit
            padX: root.confirmQuit ? 10 : 5
            padY: root.confirmQuit ? 5 : 3
            text: root.confirmQuit ? "󰐥  Quit?" : "󰐥"
            enabled: root.player !== null || (root.host && root.host.tidalWindowOpen)
            onClicked: {
              if (root.confirmQuit) { root.confirmQuit = false; root.host.quitTidal() }
              else root.confirmQuit = true
            }
          }
          Chip {
            id: gearBtn
            theme: root.theme
            flat: !root.showSettings
            icon: true
            padX: 5
            padY: 3
            text: "󰢻"
            color: root.showSettings ? root.theme.accentSoft : gearBtn.fillColor
            border.color: root.showSettings ? root.theme.accent : (gearBtn.hovered ? root.theme.line : "transparent")
            onClicked: root.showSettings = !root.showSettings
          }
        }

        Divider {}

        // ================= now playing =================
        Column {
          width: parent.width
          spacing: 9
          visible: !root.showSettings

          RowLayout {
            width: parent.width
            spacing: 14

            // Album art — player artwork first, cross-fading to HD when found.
            Rectangle {
              Layout.preferredWidth: 112
              Layout.preferredHeight: 112
              Layout.alignment: Qt.AlignTop
              radius: root.theme.radius
              color: root.theme.field
              border.width: 1
              border.color: root.theme.line
              clip: true

              Image {
                id: artImg
                anchors.fill: parent
                anchors.margins: 1
                source: root.host ? root.host.artUrl : ""
                cache: false
                sourceSize: Qt.size(360, 360)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                mipmap: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Style.duration(250) } }
              }
              Image {
                id: hdArtImg
                anchors.fill: parent
                anchors.margins: 1
                source: root.host ? root.host.hdArtUrl : ""
                sourceSize: Qt.size(360, 360)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                mipmap: true
                opacity: root.hdShown ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
              }
              PlainText {
                anchors.centerIn: parent
                visible: artImg.status !== Image.Ready && !root.hdShown
                text: "󰝚"
                color: root.theme.muted
                font.pixelSize: 28
              }
              Rectangle {
                visible: root.hdShown
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 3
                width: hdLabel.implicitWidth + 6
                height: hdLabel.implicitHeight + 2
                radius: 0
                color: Qt.rgba(root.theme.bg.r, root.theme.bg.g, root.theme.bg.b, 0.85)
                border.width: 1
                border.color: root.theme.accent
                PlainText {
                  id: hdLabel
                  anchors.centerIn: parent
                  text: "HD"
                  color: root.theme.accent
                  font.pixelSize: root.theme.small - 1
                  font.bold: true
                }
              }
            }

            ColumnLayout {
              Layout.fillWidth: true
              Layout.preferredHeight: 112
              Layout.alignment: Qt.AlignTop
              spacing: 3

              Marquee {
                Layout.fillWidth: true
                text: root.hasTrack ? root.host.title : "Nothing playing"
                color: root.theme.fg
                edgeColor: root.theme.bg
                font.family: root.theme.font
                font.pixelSize: root.theme.big
                font.bold: true
                running: root.opened
              }
              Marquee {
                Layout.fillWidth: true
                text: root.hasTrack ? root.host.artist : "Open Tidal and start a track"
                color: root.hasTrack ? root.theme.accent : root.theme.muted
                edgeColor: root.theme.bg
                font.family: root.theme.font
                font.pixelSize: root.theme.body
                running: root.opened
              }
              Marquee {
                Layout.fillWidth: true
                visible: root.hasTrack && root.host.album !== ""
                text: root.hasTrack ? root.host.album : ""
                color: root.theme.muted
                edgeColor: root.theme.bg
                font.family: root.theme.font
                font.pixelSize: root.theme.small
                running: root.opened
              }

              Item { Layout.fillHeight: true; Layout.minimumHeight: 6 }

              Row {
                spacing: 6
                visible: root.player !== null
                Chip {
                  theme: root.theme; icon: true; padX: 15; padY: 3
                  text: "󰒮"
                  enabled: root.player !== null && root.player.canGoPrevious
                  onClicked: root.player.previous()
                }
                Chip {
                  theme: root.theme; icon: true; primary: true; padX: 26; padY: 3
                  text: root.player && root.player.isPlaying ? "󰏤" : "󰐊"
                  enabled: root.player !== null && root.player.canTogglePlaying
                  onClicked: root.player.togglePlaying()
                }
                Chip {
                  theme: root.theme; icon: true; padX: 15; padY: 3
                  text: "󰒭"
                  enabled: root.player !== null && root.player.canGoNext
                  onClicked: root.player.next()
                }
              }
            }
          }

          // Spectrum visualiser (optional)
          Visualizer {
            width: parent.width
            height: 26
            color: root.theme.accent
            active: root.opened && root.player !== null && root.player.isPlaying && root.host && root.host.showVisualizer
            visible: root.host ? root.host.showVisualizer : false
          }

          Divider {}

          // Progress — click to seek
          Column {
            width: parent.width
            spacing: 3
            visible: root.hasTrack && root.player !== null && root.player.length > 0

            Item {
              width: parent.width
              height: 10
              Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 2
                radius: 0
                color: root.theme.line
                Rectangle {
                  width: root.player && root.player.length > 0
                    ? Math.min(1, root.player.position / root.player.length) * parent.width : 0
                  height: parent.height
                  radius: 0
                  color: root.theme.accent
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
              PlainText {
                text: root.player ? root.mmss(root.player.position) : ""
                color: root.theme.muted; font.pixelSize: root.theme.small
              }
              Item { Layout.fillWidth: true }
              PlainText {
                text: root.player ? root.mmss(root.player.length) : ""
                color: root.theme.muted; font.pixelSize: root.theme.small
              }
            }
          }
        }

        // ================= settings =================
        Column {
          width: parent.width
          spacing: 9
          visible: root.showSettings

          RowLayout {
            width: parent.width
            spacing: 10
            Field {
              id: matchField
              theme: root.theme
              Layout.fillWidth: true
              Layout.preferredWidth: 2
              label: "Window match"
              text: root.host ? root.host.match : "tidal"
            }
            Field {
              id: urlField
              theme: root.theme
              Layout.fillWidth: true
              Layout.preferredWidth: 3
              label: "Fallback URL"
              text: root.host ? root.host.webUrl : ""
            }
          }

          RowLayout {
            width: parent.width
            PlainText { text: "Player Scope" }
            Item { Layout.fillWidth: true }
            Row {
              spacing: -1
              Chip {
                theme: root.theme; padY: 5
                text: "Tidal only"
                selected: root.host && !root.host.anyPlayer
                onClicked: { root.host.anyPlayer = false; root.host.saveConfig() }
              }
              Chip {
                theme: root.theme; padY: 5
                text: "Any player"
                selected: root.host && root.host.anyPlayer
                onClicked: { root.host.anyPlayer = true; root.host.saveConfig() }
              }
            }
          }

          ToggleRow {
            theme: root.theme
            width: parent.width
            title: "HD Artwork"
            description: "Fetch high-res cover art"
            checked: root.host ? root.host.hdArtwork : true
            onToggled: function(v) { root.host.hdArtwork = v; root.host.saveConfig() }
          }
          ToggleRow {
            theme: root.theme
            width: parent.width
            title: "Audio Visualiser"
            description: "Animated bars inside player"
            checked: root.host ? root.host.showVisualizer : false
            onToggled: function(v) { root.host.showVisualizer = v; root.host.saveConfig() }
          }
          ToggleRow {
            theme: root.theme
            width: parent.width
            title: "Debug Logging"
            description: "Output MPRIS events to log"
            checked: root.host ? root.host.debugLog : false
            onToggled: function(v) {
              root.host.debugLog = v
              root.host.saveConfig()
              if (!v) root.host.runHelper("clearlog")
            }
          }

          Divider {}

          // Footer: which player is matched, and Save.
          RowLayout {
            width: parent.width
            spacing: 8
            Rectangle {
              Layout.alignment: Qt.AlignVCenter
              implicitWidth: 7; implicitHeight: 7
              color: root.player ? root.theme.accent
                   : (root.host && root.host.tidalWindowOpen ? root.theme.muted : root.theme.urgent)
            }
            PlainText {
              Layout.fillWidth: true
              elide: Text.ElideRight
              font.pixelSize: root.theme.small
              color: root.theme.muted
              text: root.player
                ? (root.player.identity || root.player.dbusName || "Player")
                  + (root.player.trackTitle ? "  ·  " + root.player.trackTitle : "")
                : (root.host && root.host.tidalWindowOpen ? "Tidal window open · no player" : "No Tidal window found")
            }
            Chip {
              theme: root.theme
              primary: true
              bold: true
              padX: 22
              padY: 7
              fontSize: root.theme.body
              text: "Save"
              onClicked: {
                root.host.match = matchField.text.trim() || "tidal"
                root.host.webUrl = urlField.text.trim() || "https://listen.tidal.com"
                root.host.saveConfig()
                root.showSettings = false
              }
            }
          }
        }
      }
    }
  }
}
