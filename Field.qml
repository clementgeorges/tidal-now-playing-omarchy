import QtQuick

// Labelled themed text input with a small uppercase caption.
Item {
  id: f
  property var theme
  property string label: ""
  property string placeholder: ""
  property alias text: input.text
  signal edited()

  implicitWidth: 120
  implicitHeight: (label !== "" ? caption.implicitHeight + 6 : 0) + box.height

  function focusInput() { input.forceActiveFocus() }

  Text {
    id: caption
    visible: f.label !== ""
    textFormat: Text.PlainText
    text: f.label.toUpperCase()
    color: f.theme.subtle
    font.family: f.theme.font
    font.pixelSize: f.theme.small
    font.letterSpacing: 1
  }

  Rectangle {
    id: box
    y: f.label !== "" ? caption.implicitHeight + 6 : 0
    width: f.width
    height: input.implicitHeight + 14
    radius: f.theme.radius
    color: f.theme.field
    border.width: 1
    border.color: input.activeFocus ? f.theme.accent : f.theme.line

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onPressed: function(mouse) { input.forceActiveFocus(); mouse.accepted = false }
    }

    TextInput {
      id: input
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: 9
      anchors.rightMargin: 9
      color: f.theme.fg
      selectionColor: f.theme.accent
      selectedTextColor: f.theme.bg
      font.family: f.theme.font
      font.pixelSize: f.theme.body
      selectByMouse: true
      clip: true
      onTextEdited: f.edited()
    }

    Text {
      anchors.left: input.left
      anchors.verticalCenter: parent.verticalCenter
      visible: input.text === "" && !input.activeFocus
      textFormat: Text.PlainText
      text: f.placeholder
      color: f.theme.muted
      font.family: f.theme.font
      font.pixelSize: f.theme.body
    }
  }
}
