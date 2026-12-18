import QtQuick
import QtQuick.Effects
import "Xp.js" as Xp

// My Computer: items grouped under bold headings with a blue rule that fades
// to the right ("Files Stored on This Computer", "Hard Disk Drives", "Devices
// with Removable Storage"). sections: [{ title, items: [{ path, name, icon, sub }] }]
Item {
  id: view

  property var explorer
  property var sections: []
  property string mode: "tiles"

  readonly property bool big: mode === "tiles" || mode === "thumbnails"
  readonly property int cellW: big ? 252 : mode === "icons" ? 80 : 230
  readonly property int cellH: big ? 56 : mode === "icons" ? 76 : 18

  Rectangle { anchors.fill: parent; color: Xp.contentBackground }

  Flickable {
    id: flick
    anchors.fill: parent
    anchors.rightMargin: vbar.visible ? vbar.width : 0
    contentWidth: width
    contentHeight: column.height + 12
    interactive: false
    clip: true

    MouseArea {
      width: flick.width
      height: Math.max(flick.height, column.height + 12)
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onPressed: function(mouse) {
        view.forceActiveFocus()
        view.explorer.backgroundPressed(mouse.modifiers, mouse.button)
        if (mouse.button === Qt.RightButton) {
          var p = mapToItem(view.explorer.overlay, mouse.x, mouse.y)
          view.explorer.contextMenuAt(p.x, p.y)
        }
      }
    }

    Column {
      id: column
      width: flick.width

      Repeater {
        model: view.sections
        delegate: Column {
          id: section
          required property var modelData
          width: column.width
          visible: modelData.items.length > 0

          // Heading and its fading rule.
          Item {
            width: parent.width
            height: 18
            XpText {
              textFormat: Text.PlainText
              x: 13
              y: 3
              text: section.modelData.title
              font.family: Xp.font
              font.pixelSize: Xp.fontSize
              font.bold: true
              renderType: Text.NativeRendering
            }
            Rectangle {
              y: 17
              width: Math.min(300, parent.width)
              height: 1
              gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Xp.sectionRule }
                GradientStop { position: 1.0; color: "#FFFFFF" }
              }
            }
          }
          Item { width: 1; height: view.big ? 20 : 8 }

          Flow {
            x: view.big ? 3 : 10
            width: parent.width - x - 4
            Repeater {
              model: section.modelData.items
              delegate: Item {
                id: cell
                required property var modelData
                readonly property bool selected: view.explorer.selectionVersion >= 0 && view.explorer.isSelected(modelData.path)
                width: view.cellW
                height: view.cellH

                Image {
                  id: icon
                  readonly property int size: view.big ? 48 : view.mode === "icons" ? 32 : 16
                  x: view.big ? 16 : view.mode === "icons" ? (cell.width - size) / 2 : 2
                  y: view.big ? (cell.height - size) / 2 : view.mode === "icons" ? 3 : 1
                  width: size
                  height: size
                  sourceSize.width: size * 2
                  sourceSize.height: size * 2
                  smooth: true
                  mipmap: true
                  source: cell.modelData.icon
                  layer.enabled: cell.selected
                  layer.effect: MultiEffect { colorization: 0.5; colorizationColor: Xp.selection }
                }
                Rectangle {
                  x: label.x + (view.mode === "icons" ? (label.width - label.contentWidth) / 2 : 0) - 2
                  y: label.y - 1
                  width: label.contentWidth + 4
                  height: label.contentHeight + 2
                  color: Xp.selection
                  visible: cell.selected
                }
                Text {
                  id: label
                  textFormat: Text.PlainText
                  x: view.big ? 66 : view.mode === "icons" ? 2 : 22
                  y: view.big ? (cell.height - contentHeight) / 2 : view.mode === "icons" ? 3 + 32 + 4 : (cell.height - contentHeight) / 2
                  width: view.big ? cell.width - x - 6 : view.mode === "icons" ? cell.width - 4 : cell.width - x - 6
                  horizontalAlignment: view.mode === "icons" ? Text.AlignHCenter : Text.AlignLeft
                  wrapMode: view.mode === "icons" ? Text.WrapAtWordBoundaryOrAnywhere : Text.NoWrap
                  maximumLineCount: 2
                  elide: Text.ElideRight
                  font.family: Xp.font
                  font.pixelSize: Xp.fontSize
                  renderType: Text.NativeRendering
                  color: cell.selected ? Xp.selectionText : "#000000"
                  text: cell.modelData.name
                }
                MouseArea {
                  anchors.fill: parent
                  acceptedButtons: Qt.LeftButton | Qt.RightButton
                  onPressed: function(mouse) {
                    view.forceActiveFocus()
                    view.explorer.itemPressed(-1, cell.modelData.path, mouse.modifiers, mouse.button)
                    if (mouse.button === Qt.RightButton) {
                      var p = mapToItem(view.explorer.overlay, mouse.x, mouse.y)
                      view.explorer.contextMenuAt(p.x, p.y)
                    }
                  }
                  onDoubleClicked: function(mouse) {
                    if (mouse.button === Qt.LeftButton) view.explorer.openComputerItem(cell.modelData)
                  }
                }
              }
            }
          }
          Item { width: 1; height: view.big ? 14 : 10 }
        }
      }
    }
  }

  WheelHandler {
    target: null
    onWheel: function(event) {
      var dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 48
      vbar.step(-dy)
    }
  }

  XpScrollBar {
    id: vbar
    target: flick
    anchors.right: parent.right
  }
}
