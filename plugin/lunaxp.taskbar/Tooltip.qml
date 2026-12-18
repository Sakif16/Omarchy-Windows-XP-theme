import QtQuick
import Quickshell
import "Luna.js" as Luna

// The classic tooltip: pale yellow, black hairline, Tahoma 8 pt, shown just
// above the taskbar item it describes.
PopupWindow {
  id: tip

  property var parentWindow: null
  property string tipText: ""
  property bool shown: false

  visible: shown && tipText.length > 0
  color: "transparent"
  implicitWidth: Math.min(420, label.implicitWidth + 10)
  implicitHeight: label.implicitHeight + 6

  anchor.window: parentWindow
  anchor.rect.width: 1
  anchor.rect.height: 1
  anchor.edges: Edges.Top | Edges.Left
  anchor.gravity: Edges.Top | Edges.Right
  anchor.adjustment: PopupAdjustment.Slide

  function showFor(text, item) {
    if (!item || !parentWindow) return
    tip.tipText = String(text || "")
    var point = item.mapToItem(null, 0, 0)
    tip.anchor.rect.x = Math.round(point.x)
    tip.anchor.rect.y = Math.round(point.y - 3)
    tip.shown = true
  }

  function hideTip() { tip.shown = false }

  Rectangle {
    anchors.fill: parent
    color: Luna.tooltip
    border.color: "#000000"
    border.width: 1

    LunaText {
      id: label
      x: 5
      y: 3
      width: Math.min(410, implicitWidth)
      text: tip.tipText
      elide: Text.ElideNone
      wrapMode: Text.NoWrap
    }
  }
}
