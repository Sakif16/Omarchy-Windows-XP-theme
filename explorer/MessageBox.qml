import QtQuick
import "Xp.js" as Xp

// An XP message box: icon on the left, the message, buttons centered below.
//   { title, text, icon: "warning"|"error"|"info"|"question"|"recycle"|"delete",
//     buttons: ["Yes", "No"], defaultButton: 0, onResult: function(label) }
XpDialog {
  id: box

  property var spec: ({})
  signal finished(string result)

  title: spec.title || ""
  readonly property var buttons: spec.buttons || ["OK"]
  dialogWidth: Math.max(300, Math.min(480, message.implicitWidth + 90))
  dialogHeight: 30 + Math.max(32, message.height) + 22 + 23 + 22 + 3

  function iconFor(kind) {
    if (kind === "error") return "assets/tango/dialog-error.svg"
    if (kind === "info") return "assets/tango/dialog-information.svg"
    if (kind === "question") return "assets/tango/help-browser.svg"
    if (kind === "recycle") return "assets/tango/user-trash-full.svg"
    if (kind === "delete") return "assets/tango/edit-delete.svg"
    return "assets/tango/dialog-warning.svg"
  }

  onCloseRequested: box.finished(box.buttons.length > 1 ? box.buttons[box.buttons.length - 1] : box.buttons[0])

  Image {
    x: 12
    y: 16
    width: 32
    height: 32
    sourceSize.width: 64
    sourceSize.height: 64
    source: box.iconFor(box.spec.icon || "warning")
  }
  Text {
    id: message
    textFormat: Text.PlainText
    x: 58
    y: 16 + Math.max(0, (32 - height) / 2)
    width: Math.min(implicitWidth, 380)
    wrapMode: Text.Wrap
    font.family: Xp.font
    font.pixelSize: Xp.fontSize
    renderType: Text.NativeRendering
    text: box.spec.text || ""
  }
  Row {
    id: buttonRow
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 12
    spacing: 6
    Repeater {
      model: box.buttons
      delegate: XpButton {
        required property string modelData
        required property int index
        text: modelData
        isDefault: index === (box.spec.defaultButton || 0)
        onClicked: box.finished(modelData)
      }
    }
  }
  Keys.onReturnPressed: box.finished(box.buttons[box.spec.defaultButton || 0])
  Keys.onEnterPressed: box.finished(box.buttons[box.spec.defaultButton || 0])
  Component.onCompleted: forceActiveFocus()
}
