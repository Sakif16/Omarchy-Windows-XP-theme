import QtQuick

// Covers the window while a menu is open: hosts the menu, closes it on a
// click elsewhere or Esc, and lets the pointer move between menu bar titles.
Item {
  id: menuRoot

  property var items: null
  property real menuX: 0
  property real menuY: 0
  // Called with (x, y) on hover and press; returns true when the menu bar
  // took it (another title was opened or the open one toggled).
  property var menubarHook: null
  signal closed()

  readonly property bool isOpen: items !== null
  visible: isOpen
  z: 1000

  function open(menuItems, x, y) {
    menuRoot.items = menuItems
    menuRoot.menuX = x
    menuRoot.menuY = y
    menuRoot.forceActiveFocus()
  }
  function close() {
    if (menuRoot.items === null) return
    menuRoot.items = null
    menuRoot.closed()
  }
  function activate(item) {
    menuRoot.close()
    if (item && typeof item.action === "function") Qt.callLater(item.action)
  }

  Keys.onEscapePressed: menuRoot.close()

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.AllButtons
    onPositionChanged: function(mouse) { if (menuRoot.menubarHook) menuRoot.menubarHook(mouse.x, mouse.y, false) }
    onPressed: function(mouse) {
      if (menuRoot.menubarHook && menuRoot.menubarHook(mouse.x, mouse.y, true)) return
      menuRoot.close()
    }
    onWheel: function(wheel) { wheel.accepted = true }
  }

  Loader {
    active: menuRoot.isOpen
    sourceComponent: MenuPanel {
      host: menuRoot
      bounds: menuRoot
      items: menuRoot.items || []
      wantX: menuRoot.menuX
      wantY: menuRoot.menuY
    }
  }
}
