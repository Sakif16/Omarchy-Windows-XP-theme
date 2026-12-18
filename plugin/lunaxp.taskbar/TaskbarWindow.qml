import QtQuick
import Quickshell
import Quickshell.Wayland
import "Luna.js" as Luna

// One screen's taskbar: Start button, a button per window, notification area.
PanelWindow {
  id: win

  property var host: null

  anchors {
    left: true
    right: true
    bottom: true
  }
  implicitHeight: Luna.taskbarHeight
  exclusiveZone: host && host.barHidden ? 0 : Luna.taskbarHeight
  visible: !!host && !host.barHidden
  color: "transparent"

  WlrLayershell.namespace: "lunaxp-taskbar"
  WlrLayershell.layer: WlrLayer.Top
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

  Fill {
    anchors.fill: parent
    stopList: Luna.taskbarStops
  }

  StartButton {
    id: startButton
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    pressedDown: !!win.host && win.host.startOpen && win.host.startScreen === win.screen
    onClicked: win.host.toggleStart(win.screen)
  }

  // Task buttons. Each takes up to 160 px and they shrink together when the
  // row is full, as on XP.
  Item {
    id: taskArea
    anchors.left: startButton.right
    anchors.leftMargin: 10
    anchors.right: tray.left
    anchors.rightMargin: 4
    anchors.top: parent.top
    anchors.bottom: parent.bottom

    readonly property var tasks: win.host ? win.host.tasks : []
    readonly property real buttonWidth: tasks.length === 0 ? 0
      : Math.max(26, Math.min(160, Math.floor((width - (tasks.length - 1) * 2) / tasks.length)))

    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Repeater {
        model: taskArea.tasks

        delegate: TaskButton {
          required property var modelData
          task: modelData
          width: taskArea.buttonWidth
          host: win.host
          onShowTip: function(text, item) { tip.showFor(text, item) }
          onHideTip: tip.hideTip()
          onContextMenu: function(x) {
            win.host.closeStart()
            win.host.volumeScreen = null
            win.host.windowMenu = { task: modelData, screen: win.screen, x: x }
          }
        }
      }
    }
  }

  NotificationArea {
    id: tray
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    host: win.host
    panelWindow: win
    onShowTip: function(text, item) { tip.showFor(text, item) }
    onHideTip: tip.hideTip()
  }

  Tooltip {
    id: tip
    parentWindow: win
  }
}
