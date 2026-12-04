import QtQuick

// A bordered settings card: title + description on the left, ON/OFF box on the right.
Rectangle {
  id: row
  property var theme
  property string title: ""
  property string description: ""
  property bool checked: false
  signal toggled(bool value)

  implicitHeight: textCol.implicitHeight + 18
  radius: theme.radius
  color: mouse.containsMouse ? theme.hover : theme.field
  border.width: 1
  border.color: theme.line

  Column {
    id: textCol
    anchors.left: parent.left
    anchors.leftMargin: 10
    anchors.right: box.left
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 3
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: row.title
      color: row.theme.fg
      font.family: row.theme.font
      font.pixelSize: row.theme.body
      font.bold: true
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      visible: text !== ""
      textFormat: Text.PlainText
      text: row.description
      color: row.theme.subtle
      font.family: row.theme.font
      font.pixelSize: row.theme.small
      elide: Text.ElideRight
    }
  }

  Rectangle {
    id: box
    anchors.right: parent.right
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    width: 36
    height: 24
    radius: row.theme.radius
    color: row.checked ? row.theme.accent : "transparent"
    border.width: 1
    border.color: row.checked ? row.theme.accent : row.theme.line
    Text {
      anchors.centerIn: parent
      textFormat: Text.PlainText
      text: row.checked ? "ON" : "OFF"
      color: row.checked ? row.theme.bg : row.theme.fg
      font.family: row.theme.font
      font.pixelSize: row.theme.small
      font.bold: true
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: row.toggled(!row.checked)
  }
}
