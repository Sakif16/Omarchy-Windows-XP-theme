import QtQuick
import "Xp.js" as Xp

// A Luna text box: white, 21 px, blue-gray border.
Rectangle {
  id: field

  property alias text: input.text
  signal accepted()

  height: 21
  color: "#FFFFFF"
  border.color: Xp.fieldBorder

  function focusField() { input.forceActiveFocus(); input.selectAll() }

  TextInput {
    id: input
    x: 3
    width: parent.width - 6
    anchors.verticalCenter: parent.verticalCenter
    font.family: Xp.font
    font.pixelSize: Xp.fontSize
    renderType: Text.NativeRendering
    selectByMouse: true
    selectionColor: Xp.selection
    selectedTextColor: Xp.selectionText
    clip: true
    onAccepted: field.accepted()
  }
}
