import QtQuick
import "Xp.js" as Xp

// Tahoma 8 pt, plain text only: file names never interpret markup.
//
// Bold: Wine's Tahoma Bold draws its small sizes with one-pixel stems, where
// XP's has two. A second copy one pixel to the right gives XP's weight.
Text {
  id: label
  textFormat: Text.PlainText
  font.family: Xp.font
  font.pixelSize: Xp.fontSize
  renderType: Text.NativeRendering
  elide: Text.ElideRight
  verticalAlignment: Text.AlignVCenter
  color: "#000000"

  Text {
    visible: label.font.bold && label.font.family === Xp.font && label.font.pixelSize <= 13 && label.text !== ""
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
    lineHeight: label.lineHeight
    lineHeightMode: label.lineHeightMode
    horizontalAlignment: label.horizontalAlignment
    verticalAlignment: label.verticalAlignment
  }
}
