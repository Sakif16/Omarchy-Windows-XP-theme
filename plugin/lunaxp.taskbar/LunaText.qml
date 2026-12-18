import QtQuick
import "Luna.js" as Luna

// Tahoma 8 pt, plain text only: labels never interpret markup.
//
// Bold: Wine's Tahoma Bold draws its small sizes with one-pixel stems, where
// XP's has two. A second copy one pixel to the right gives XP's weight.
Text {
  id: label
  textFormat: Text.PlainText
  font.family: Luna.fontUi
  font.pixelSize: Luna.fontSize
  renderType: Text.NativeRendering
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
  color: "#000000"

  Text {
    visible: label.font.bold && label.font.family === Luna.fontUi && label.font.pixelSize <= 13 && label.text !== ""
    x: 1
    width: label.width
    height: label.height
    textFormat: Text.PlainText
    text: label.text
    font: label.font
    color: label.color
    renderType: label.renderType
    elide: label.elide
    wrapMode: label.wrapMode
    maximumLineCount: label.maximumLineCount
    horizontalAlignment: label.horizontalAlignment
    verticalAlignment: label.verticalAlignment
  }
}
