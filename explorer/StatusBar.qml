import QtQuick
import "Xp.js" as Xp

// The status bar: what is shown or selected, its size, and the zone ("My
// Computer") on the right, in etched panels, with the size grip.
Rectangle {
  id: bar

  property string text: ""
  property string size: ""
  property url zoneIcon
  property string zone: "My Computer"

  height: 22
  color: Xp.face
  Rectangle { width: parent.width; height: 1; color: "#FFFFFF" }

  component Panel: Item {
    property alias label: panelText.text
    property alias icon: panelIcon.source
    height: bar.height - 4
    y: 3
    Rectangle { width: parent.width; height: 1; color: "#ACA899" }
    Rectangle { width: 1; height: parent.height; color: "#ACA899" }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#FFFFFF" }
    Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#FFFFFF" }
    Image {
      id: panelIcon
      x: 4
      anchors.verticalCenter: parent.verticalCenter
      width: visible ? 16 : 0
      height: 16
      visible: source != ""
      sourceSize.width: 32
      sourceSize.height: 32
    }
    XpText {
      id: panelText
      x: panelIcon.visible ? 24 : 5
      width: parent.width - x - 4
      height: parent.height
    }
  }

  Panel { x: 2; width: bar.width - 2 - 104 - 160 - 18; label: bar.text }
  Panel { x: bar.width - 104 - 160 - 16; width: 104; label: bar.size }
  Panel { x: bar.width - 160 - 14; width: 160; label: bar.zone; icon: bar.zoneIcon }

  // Size grip: diagonal dots in the corner.
  Repeater {
    model: [[10, 2], [6, 6], [10, 6], [2, 10], [6, 10], [10, 10]]
    delegate: Item {
      required property var modelData
      x: bar.width - 14 + modelData[0]
      y: bar.height - 14 + modelData[1]
      Rectangle { x: 1; y: 1; width: 2; height: 2; color: "#FFFFFF" }
      Rectangle { width: 2; height: 2; color: "#ACA899" }
    }
  }
}
