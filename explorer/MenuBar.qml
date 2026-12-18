import QtQuick
import "Xp.js" as Xp

// The menu bar band: File Edit View Favorites Tools Help on the left, the
// "throbber" box on the right. A title lights up in the selection color under
// the pointer and while its menu is open.
Item {
  id: bar

  property var titles: ["File", "Edit", "View", "Favorites", "Tools", "Help"]
  property string openTitle: ""
  signal titleActivated(string title, real x, real y)

  height: 22

  Rectangle { anchors.fill: parent; color: Xp.bandFace }

  Row {
    id: row
    x: 2
    height: parent.height
    Repeater {
      model: bar.titles
      delegate: Item {
        id: title
        required property string modelData
        width: text.implicitWidth + 14
        height: row.height
        readonly property bool lit: bar.openTitle === modelData || (bar.openTitle === "" && mouse.containsMouse)
        Rectangle {
          anchors.fill: parent
          anchors.topMargin: 2
          anchors.bottomMargin: 1
          color: Xp.selection
          visible: title.lit
        }
        XpText {
          id: text
          anchors.centerIn: parent
          text: title.modelData
          color: title.lit ? Xp.selectionText : "#000000"
          elide: Text.ElideNone
        }
        MouseArea {
          id: mouse
          anchors.fill: parent
          hoverEnabled: true
          onPressed: bar.titleActivated(title.modelData, title.x + row.x, bar.height)
        }
      }
    }
  }

  // Which title is under x (in the bar's coordinates), for the menu layer.
  function titleAt(x, y) {
    if (y < 0 || y >= bar.height) return null
    for (var i = 0; i < row.children.length; i++) {
      var child = row.children[i]
      if (!child.modelData) continue
      var left = row.x + child.x
      if (x >= left && x < left + child.width) return { title: child.modelData, x: left }
    }
    return null
  }

  // The box at the right end, where XP shows its animated logo.
  Rectangle {
    anchors.right: parent.right
    width: 38
    height: parent.height
    gradient: Gradient {
      GradientStop { position: 0.0; color: "#FFFFFF" }
      GradientStop { position: 1.0; color: "#ECE9D8" }
    }
    Rectangle { width: 1; height: parent.height; color: Xp.bandRuleDark }
    Rectangle { x: 1; width: 1; height: parent.height; color: Xp.bandRuleLight }
    Image {
      anchors.centerIn: parent
      source: "assets/omarchy-mark-dark.svg"
      sourceSize.width: 18
      sourceSize.height: 18
      opacity: 0.85
    }
  }
}
