import QtQuick
import "Luna.js" as Luna

// A cascading menu like All Programs: small icons, folders open to the
// right after a short hover, and a list too tall for the screen wraps into
// more columns. Positioned in its overlay window's coordinates.
//
// items: [{ kind: "app"|"folder"|"file"|"empty", name, icons, entry, url, items }]
Item {
  id: menu

  property var host: null
  property var items: []
  // Where the menu hangs from: its left edge, and either its bottom
  // (growUp) or its top.
  property real originX: 0
  property real originY: 0
  property bool growUp: false
  property real boundsWidth: 1920
  property real boundsHeight: 1080
  property int depth: 0

  readonly property int rowHeight: 22
  readonly property int columnWidth: {
    var widest = 160
    for (var i = 0; i < items.length; i++) widest = Math.max(widest, Math.ceil(measure.advanceWidth(String(items[i].name || ""))))
    return Math.min(300, widest + 16 + 30 + 18)
  }
  readonly property int maxRows: Math.max(1, Math.floor((boundsHeight - 8) / rowHeight))
  readonly property int rowCount: Math.max(1, Math.min(items.length, maxRows))
  readonly property int columnCount: Math.max(1, Math.ceil(items.length / rowCount))

  width: columnCount * columnWidth + 4
  height: rowCount * rowHeight + 4
  x: Math.max(0, Math.min(originX, boundsWidth - width))
  y: growUp ? Math.max(0, originY - height) : Math.max(0, Math.min(originY, boundsHeight - height))

  property int openIndex: -1
  property int hoverIndex: -1
  property int pendingIndex: -1

  function closeChild() {
    openIndex = -1
  }

  FontMetrics {
    id: measure
    font.family: Luna.fontUi
    font.pixelSize: Luna.fontSize
  }

  // Drop shadow.
  Rectangle {
    x: 3
    y: 3
    width: parent.width
    height: parent.height
    color: "#000000"
    opacity: 0.25
  }

  Rectangle {
    anchors.fill: parent
    color: "#FFFFFF"
    border.color: "#ACA899"
    border.width: 1
  }

  // Swallow clicks on the menu's own background.
  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
  }

  Grid {
    x: 2
    y: 2
    flow: Grid.TopToBottom
    rows: menu.rowCount

    Repeater {
      model: menu.items

      delegate: Item {
        id: row
        required property var modelData
        required property int index
        width: menu.columnWidth
        height: menu.rowHeight

        readonly property bool lit: menu.hoverIndex === index || menu.openIndex === index
        readonly property bool isFolder: modelData.kind === "folder"
        readonly property bool isEmpty: modelData.kind === "empty"

        Rectangle {
          anchors.fill: parent
          color: Luna.menuHighlight
          visible: row.lit && !row.isEmpty
        }

        AppIcon {
          id: icon
          visible: !row.isEmpty
          size: 16
          x: 6
          anchors.verticalCenter: parent.verticalCenter
          fallbackName: row.isFolder ? "folder" : "application-x-executable"
          names: row.isFolder ? [Qt.resolvedUrl("assets/folder.png")] : (row.modelData.icons || [])
        }

        LunaText {
          anchors.left: icon.right
          anchors.leftMargin: 8
          anchors.right: arrow.left
          anchors.rightMargin: 4
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.name
          color: row.isEmpty ? "#ACA899" : (row.lit ? "#FFFFFF" : "#000000")
        }

        Image {
          id: arrow
          visible: row.isFolder
          source: Qt.resolvedUrl(row.lit ? "assets/menu-arrow-white.svg" : "assets/menu-arrow.svg")
          width: 4
          height: 7
          sourceSize.width: 8
          sourceSize.height: 14
          anchors.right: parent.right
          anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          enabled: !row.isEmpty
          onEntered: {
            menu.hoverIndex = row.index
            menu.pendingIndex = row.isFolder ? row.index : -1
            openDelay.restart()
          }
          onExited: if (menu.hoverIndex === row.index) menu.hoverIndex = -1
          onClicked: {
            if (row.isFolder) {
              openDelay.stop()
              menu.openIndex = row.index
              return
            }
            if (!menu.host) return
            if (row.modelData.kind === "app") menu.host.launch(row.modelData.entry)
            else if (row.modelData.kind === "file") menu.host.openPath(row.modelData.path)
            menu.host.closeStart()
          }
        }
      }
    }
  }

  Timer {
    id: openDelay
    interval: 400
    onTriggered: menu.openIndex = menu.pendingIndex
  }

  Loader {
    id: child
    active: menu.openIndex >= 0 && menu.openIndex < menu.items.length && menu.items[menu.openIndex].kind === "folder"
    source: "CascadeMenu.qml"
    onLoaded: menu.placeChild()
    // The child is placed in this menu's parent (the overlay), not inside
    // this menu, so its coordinates are the overlay's.
    parent: menu.parent
  }

  onOpenIndexChanged: if (child.item && child.active) menu.placeChild()

  function placeChild() {
    var target = child.item
    var index = menu.openIndex
    if (!target || index < 0 || index >= menu.items.length) return
    var column = Math.floor(index / menu.rowCount)
    var rowInColumn = index % menu.rowCount
    var entry = menu.items[index]
    target.openIndex = -1
    target.hoverIndex = -1
    target.host = menu.host
    target.items = entry.items && entry.items.length > 0 ? entry.items : [{ kind: "empty", name: "(Empty)" }]
    target.depth = menu.depth + 1
    target.boundsWidth = Qt.binding(function() { return menu.boundsWidth })
    target.boundsHeight = Qt.binding(function() { return menu.boundsHeight })
    target.originX = menu.x + 2 + (column + 1) * menu.columnWidth - 2
    target.originY = menu.y + 2 + rowInColumn * menu.rowHeight - 2
  }
}
