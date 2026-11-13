import QtQuick
import Quickshell.Io

// Spectrum bars. Uses cava (real audio from PipeWire) when it's installed;
// otherwise a gentle simulated animation. Only runs while `active` is true.
Item {
  id: viz
  property bool active: false
  property color color: "white"
  property int bars: 32
  property var levels: []
  property bool usingCava: false
  property bool cavaFailed: false
  readonly property string conf: Qt.resolvedUrl("cava.conf").toString().replace("file://", "")

  Component.onCompleted: viz.levels = new Array(viz.bars).fill(0)

  Process {
    id: cava
    command: ["sh", "-c", "exec cava -p \"$1\"", "sh", viz.conf]
    running: viz.active && !viz.cavaFailed
    stdout: SplitParser {
      splitMarker: "\n"
      onRead: function(data) {
        var parts = data.split(";")
        var out = []
        for (var i = 0; i < viz.bars && i < parts.length; i++) out.push((parseInt(parts[i]) || 0) / 100)
        if (out.length) { viz.levels = out; viz.usingCava = true }
      }
    }
    onExited: function(code, status) {
      // 127 = cava not installed; anything else while we wanted it running = can't capture
      if (viz.active && !viz.usingCava) viz.cavaFailed = true
    }
  }

  // Fallback animation when cava isn't available
  Timer {
    interval: 70
    repeat: true
    running: viz.active && viz.cavaFailed
    onTriggered: {
      var t = Date.now() / 1000, out = []
      for (var i = 0; i < viz.bars; i++) {
        var base = 0.35 + 0.25 * Math.sin(t * 2.1 + i * 0.45) + 0.2 * Math.sin(t * 3.7 - i * 0.8)
        var prev = viz.levels[i] || 0
        out.push(Math.max(0.05, prev * 0.55 + (base + Math.random() * 0.3) * 0.45))
      }
      viz.levels = out
    }
  }

  // Settle to zero when stopped
  onActiveChanged: if (!active) { viz.usingCava = false; viz.levels = new Array(viz.bars).fill(0) }

  Row {
    anchors.fill: parent
    spacing: 2
    Repeater {
      model: viz.bars
      delegate: Item {
        required property int index
        width: (viz.width - (viz.bars - 1) * 2) / viz.bars
        height: viz.height
        Rectangle {
          anchors.bottom: parent.bottom
          width: parent.width
          height: Math.max(2, (viz.levels[index] || 0) * parent.height)
          radius: Math.min(2, width / 2)
          color: viz.color
          opacity: 0.35 + 0.65 * (viz.levels[index] || 0)
          Behavior on height { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }
        }
      }
    }
  }
}
