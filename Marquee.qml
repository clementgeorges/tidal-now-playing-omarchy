import QtQuick

// Single-line text that slides back and forth when it doesn't fit.
Item {
  id: mq
  property alias text: label.text
  property alias color: label.color
  property alias font: label.font
  property bool running: true

  readonly property real overflow: Math.max(0, label.implicitWidth - mq.width)
  implicitHeight: label.implicitHeight
  clip: true

  Text {
    id: label
    x: 0
    anchors.verticalCenter: parent.verticalCenter
  }

  // fade the edge so cut-off text doesn't look chopped
  Rectangle {
    visible: mq.overflow > 0
    anchors.right: parent.right
    width: 18
    height: parent.height
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0.0; color: "transparent" }
      GradientStop { position: 1.0; color: mq.edgeColor }
    }
    opacity: label.x > -mq.overflow + 1 ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 200 } }
  }
  property color edgeColor: "black"

  SequentialAnimation {
    id: slide
    loops: Animation.Infinite
    running: mq.running && mq.overflow > 0 && mq.visible
    PauseAnimation { duration: 1800 }
    NumberAnimation { target: label; property: "x"; to: -mq.overflow; duration: Math.max(800, mq.overflow * 28); easing.type: Easing.InOutSine }
    PauseAnimation { duration: 1400 }
    NumberAnimation { target: label; property: "x"; to: 0; duration: Math.max(800, mq.overflow * 28); easing.type: Easing.InOutSine }
    onRunningChanged: if (!running) label.x = 0
  }

  onTextChanged: { label.x = 0; if (slide.running) slide.restart() }
}
