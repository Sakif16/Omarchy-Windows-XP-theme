import QtQuick
import Quickshell
import Quickshell.Wayland
import "Luna.js" as Luna

// The window menu a task button's right click opens.
PanelWindow {
  id: win

  property var host: null
  property var info: null
  property bool open: false

  screen: info ? info.screen : null
  visible: open && !!screen
  color: "transparent"
  anchors { left: true; right: true; top: true; bottom: true }
  exclusionMode: ExclusionMode.Normal
  WlrLayershell.namespace: "lunaxp-window-menu"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  readonly property var task: info ? info.task : null

  function act(name) {
    var t = win.task
    win.host.windowMenu = null
    if (!t) return
    if (name === "restore") win.host.restoreTask(t)
    else if (name === "minimize") win.host.minimizeTask(t)
    else if (name === "maximize") win.host.maximizeTask(t)
    else if (name === "close") win.host.closeTask(t)
  }

  Item {
    anchors.fill: parent
    focus: win.open
    Keys.onEscapePressed: win.host.windowMenu = null

    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: win.host.windowMenu = null
    }

    Rectangle {
      x: menu.x + 3
      y: menu.y + 3
      width: menu.width
      height: menu.height
      color: "#000000"
      opacity: 0.25
    }

    Rectangle {
      id: menu
      width: 180
      height: column.implicitHeight + 6
      x: Math.max(0, Math.min(parent.width - width, win.info ? win.info.x : 0))
      y: parent.height - height
      color: "#FFFFFF"
      border.color: "#ACA899"

      MouseArea { anchors.fill: parent }

      Column {
        id: column
        x: 3
        y: 3
        width: parent.width - 6

        MenuRow { text: "Restore"; enabledState: !!win.task && win.task.minimized; onActivated: win.act("restore") }
        MenuRow { text: "Minimize"; enabledState: !!win.task && !win.task.minimized; onActivated: win.act("minimize") }
        MenuRow { text: "Maximize"; enabledState: !!win.task; onActivated: win.act("maximize") }
        Item {
          width: column.width
          height: 7
          Rectangle { anchors.verticalCenter: parent.verticalCenter; x: 1; width: parent.width - 2; height: 1; color: "#ACA899" }
        }
        MenuRow { text: "Close"; shortcut: "Alt+F4"; bold: true; onActivated: win.act("close") }
      }
    }
  }

  component MenuRow: Item {
    id: row
    property string text: ""
    property string shortcut: ""
    property bool bold: false
    property bool enabledState: true
    signal activated()
    width: column.width
    height: 22
    readonly property bool lit: rowMouse.containsMouse && enabledState
    Rectangle { anchors.fill: parent; color: Luna.menuHighlight; visible: row.lit }
    LunaText {
      x: 22
      anchors.verticalCenter: parent.verticalCenter
      text: row.text
      font.bold: row.bold
      color: !row.enabledState ? "#ACA899" : (row.lit ? "#FFFFFF" : "#000000")
    }
    LunaText {
      anchors.right: parent.right
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      text: row.shortcut
      color: row.lit ? "#FFFFFF" : "#000000"
    }
    MouseArea {
      id: rowMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: if (row.enabledState) row.activated()
    }
  }
}
