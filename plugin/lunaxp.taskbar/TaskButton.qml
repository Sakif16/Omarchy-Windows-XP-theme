import QtQuick
import "Luna.js" as Luna

// One window on the taskbar. Left click focuses it, minimizes it when it is
// already in front, or brings it back when minimized; right click opens the
// window menu.
Item {
  id: button

  property var task: null
  property var host: null
  signal showTip(string text, Item item)
  signal hideTip()
  signal contextMenu(real x)

  height: 22

  readonly property bool active: !!task && task.active
  readonly property bool hovered: mouse.containsMouse

  Rectangle {
    id: face
    anchors.fill: parent
    radius: 3
    color: button.active ? (button.hovered ? Luna.taskActiveHover : Luna.taskActive)
                         : (button.hovered ? Luna.taskHover : Luna.taskIdle)
  }

  // Raised: a light top-left edge and a dark right edge. Pressed (the active
  // window): a dark inset along the top and left.
  Rectangle {
    visible: !button.active
    anchors.fill: parent
    radius: 3
    color: "transparent"
    border.width: 1
    border.color: "#FFFFFF"
    opacity: 0.18
  }
  Rectangle {
    visible: !button.active
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: 2
    anchors.bottomMargin: 2
    width: 1
    color: "#000000"
    opacity: 0.3
  }
  Rectangle {
    visible: button.active
    anchors.fill: parent
    radius: 3
    color: "transparent"
    border.width: 1
    border.color: "#000000"
    opacity: 0.35
  }
  Rectangle {
    visible: button.active
    x: 1
    y: 1
    width: parent.width - 2
    height: 1
    color: "#000000"
    opacity: 0.3
  }

  AppIcon {
    id: icon
    size: 16
    names: button.host && button.task ? button.host.iconNamesFor(button.task.appId) : []
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.active ? 1 : 0
    x: 6 + (button.active ? 1 : 0)
  }

  LunaText {
    anchors.left: icon.right
    anchors.leftMargin: 4
    anchors.right: parent.right
    anchors.rightMargin: 6
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.active ? 1 : 0
    text: button.task ? button.task.title : ""
    color: "#FFFFFF"
    font.bold: false
    visible: button.width > 40
  }

  Timer {
    id: tipDelay
    interval: 600
    onTriggered: if (button.hovered && button.task) button.showTip(button.task.title, button)
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onEntered: tipDelay.restart()
    onExited: { tipDelay.stop(); button.hideTip() }
    onPressed: { tipDelay.stop(); button.hideTip() }
    onClicked: function(event) {
      if (!button.host || !button.task) return
      if (event.button === Qt.RightButton) {
        var point = button.mapToItem(null, event.x, 0)
        button.contextMenu(point.x)
      } else if (event.button === Qt.LeftButton) {
        button.host.closeStart()
        button.host.activateTask(button.task)
      }
    }
  }
}
