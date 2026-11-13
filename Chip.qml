import QtQuick

// Themed button / toggle. `primary` and `selected` use inverted theme colours.
Rectangle {
  id: chip
  property var theme
  property string text: ""
  property bool selected: false
  property bool primary: false
  property bool wide: false
  property bool large: primary      // button size, independent of fill style
  signal clicked()

  readonly property bool filled: selected || primary
  implicitWidth: label.implicitWidth + (wide ? 28 : 16)
  implicitHeight: label.implicitHeight + (large ? 12 : 8)
  radius: theme.radius
  opacity: enabled ? 1 : 0.4
  color: filled ? theme.fg : (mouse.containsMouse ? theme.hover : "transparent")
  border.width: 1
  border.color: filled ? theme.fg : theme.line

  Text {
    id: label
    anchors.centerIn: parent
    text: chip.text
    color: chip.filled ? chip.theme.bg : chip.theme.fg
    font.family: chip.theme.font
    font.pixelSize: chip.large ? chip.theme.body : chip.theme.small
    font.bold: chip.large
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: chip.clicked()
  }
}
