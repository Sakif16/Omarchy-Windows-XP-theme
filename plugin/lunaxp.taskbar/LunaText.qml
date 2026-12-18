import QtQuick
import "Luna.js" as Luna

// Tahoma 8 pt, plain text only: labels never interpret markup.
Text {
  textFormat: Text.PlainText
  font.family: Luna.fontUi
  font.pixelSize: Luna.fontSize
  renderType: Text.NativeRendering
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
  color: "#000000"
}
