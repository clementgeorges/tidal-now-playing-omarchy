import QtQuick

// Labelled themed text input (text, number or password).
Item {
  id: f
  property var theme
  property string label: ""
  property string suffix: ""
  property string placeholder: ""
  property bool password: false
  property bool numeric: false
  property alias text: input.text
  signal edited()

  implicitWidth: 120
  implicitHeight: (label !== "" ? caption.implicitHeight + 4 : 0) + box.height

  function focusInput() { input.forceActiveFocus() }

  Text {
    id: caption
    visible: f.label !== ""
    text: f.label
    color: f.theme.muted
    font.family: f.theme.font
    font.pixelSize: f.theme.small
  }

  Rectangle {
    id: box
    y: f.label !== "" ? caption.implicitHeight + 4 : 0
    width: f.width
    height: input.implicitHeight + 12
    radius: f.theme.radius
    color: f.theme.field
    border.width: 1
    border.color: input.activeFocus ? f.theme.fg : f.theme.line

    MouseArea {
      anchors.fill: parent
      cursorShape: Qt.IBeamCursor
      onPressed: function(mouse) { input.forceActiveFocus(); mouse.accepted = false }
    }

    TextInput {
      id: input
      anchors.left: parent.left
      anchors.right: sfx.left
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: 8
      anchors.rightMargin: 6
      color: f.theme.fg
      selectionColor: f.theme.fg
      selectedTextColor: f.theme.bg
      font.family: f.theme.font
      font.pixelSize: f.theme.body
      selectByMouse: true
      clip: true
      echoMode: f.password ? TextInput.Password : TextInput.Normal
      inputMethodHints: f.numeric ? Qt.ImhFormattedNumbersOnly : Qt.ImhNone
      onTextEdited: f.edited()
    }

    Text {
      anchors.left: input.left
      anchors.verticalCenter: parent.verticalCenter
      visible: input.text === "" && !input.activeFocus
      text: f.placeholder
      color: f.theme.muted
      font.family: f.theme.font
      font.pixelSize: f.theme.body
    }

    Text {
      id: sfx
      anchors.right: parent.right
      anchors.rightMargin: f.suffix !== "" ? 8 : 0
      anchors.verticalCenter: parent.verticalCenter
      text: f.suffix
      color: f.theme.muted
      font.family: f.theme.font
      font.pixelSize: f.theme.small
    }
  }
}
