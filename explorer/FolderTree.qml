import QtQuick
import "Xp.js" as Xp

// The Folders bar: Desktop at the root, then My Documents, your home folder,
// My Computer with its drives, and the Recycle Bin. Folders open lazily.
Item {
  id: tree

  property var explorer
  property var app
  signal closeRequested()

  ListModel { id: nodes }

  readonly property string desktopPath: app.dirs.desktop

  function rebuild() {
    nodes.clear()
    nodes.append({ path: tree.desktopPath, name: "Desktop", icon: app.tango("user-desktop"), depth: 0, expanded: true, expandable: false, virtualKind: "desktop" })
    nodes.append({ path: app.dirs.documents, name: "My Documents", icon: app.asset("my-documents.png"), depth: 1, expanded: false, expandable: true, virtualKind: "" })
    nodes.append({ path: app.home, name: app.userTitle, icon: app.tango("user-home"), depth: 1, expanded: false, expandable: true, virtualKind: "" })
    nodes.append({ path: Xp.COMPUTER, name: "My Computer", icon: app.tango("computer"), depth: 1, expanded: false, expandable: true, virtualKind: "computer" })
    nodes.append({ path: Xp.TRASH, name: "Recycle Bin", icon: app.tango("user-trash"), depth: 1, expanded: false, expandable: false, virtualKind: "trash" })
    tree.expand(3)
  }
  Component.onCompleted: rebuild()

  function expand(index) {
    var node = nodes.get(index)
    if (!node) return
    var depth = node.depth
    var path = node.path
    if (node.virtualKind === "computer") {
      removeChildren(index)
      var drives = app.drives.filter(function(d) { return d.mount !== "" })
      for (var i = 0; i < drives.length; i++) {
        nodes.insert(index + 1 + i, { path: drives[i].mount, name: drives[i].name, icon: app.tango(drives[i].icon),
                                      depth: depth + 1, expanded: false, expandable: true, virtualKind: "" })
      }
      nodes.setProperty(index, "expanded", true)
      return
    }
    if (node.expanded) return
    var args = ["find", path, "-mindepth", "1", "-maxdepth", "1", "-type", "d"]
    if (!app.settings.showHidden) args.push("-not", "-name", ".*")
    args.push("-printf", "%f\\n")
    app.run(args, function(code, out) {
      // The list may have changed while find ran: find the node again.
      var at = tree.indexOfPath(path, depth)
      if (at === -1) return
      tree.removeChildren(at)
      var names = String(out).split("\n").filter(function(n) { return n !== "" })
      names.sort(function(a, b) { return a.toLowerCase().localeCompare(b.toLowerCase()) })
      for (var i = 0; i < names.length; i++) {
        var child = Xp.joinPath(path, names[i])
        nodes.insert(at + 1 + i, { path: child, name: names[i], icon: app.folderIcon(child),
                                   depth: depth + 1, expanded: false, expandable: true, virtualKind: "" })
      }
      nodes.setProperty(at, "expanded", true)
      if (names.length === 0) nodes.setProperty(at, "expandable", false)
    })
  }
  function collapse(index) {
    removeChildren(index)
    nodes.setProperty(index, "expanded", false)
  }
  function removeChildren(index) {
    var depth = nodes.get(index).depth
    while (index + 1 < nodes.count && nodes.get(index + 1).depth > depth) nodes.remove(index + 1)
  }
  function indexOfPath(path, depth) {
    for (var i = 0; i < nodes.count; i++) {
      var n = nodes.get(i)
      if (n.path === path && n.depth === depth) return i
    }
    return -1
  }

  PaneHeader {
    id: header
    width: parent.width
    title: "Folders"
    onCloseRequested: tree.closeRequested()
  }

  Rectangle {
    anchors.fill: parent
    anchors.topMargin: header.height
    color: "#FFFFFF"

    ListView {
      id: list
      anchors.fill: parent
      anchors.rightMargin: vbar.visible ? vbar.width : 0
      anchors.topMargin: 2
      model: nodes
      clip: true
      interactive: false
      boundsBehavior: Flickable.StopAtBounds
      contentWidth: width
      delegate: Item {
        id: row
        required property int index
        required property string path
        required property string name
        required property string icon
        required property int depth
        required property bool expanded
        required property bool expandable
        readonly property bool current: tree.explorer.location === path
        width: list.width
        height: 18
        readonly property int indent: 4 + depth * 19

        // Plus/minus box.
        Rectangle {
          visible: row.expandable && row.depth > 0
          x: row.indent
          anchors.verticalCenter: parent.verticalCenter
          width: 9
          height: 9
          border.color: "#7B8EA9"
          gradient: Gradient {
            GradientStop { position: 0.0; color: "#FFFFFF" }
            GradientStop { position: 1.0; color: "#DAD6C8" }
          }
          Rectangle { x: 2; y: 4; width: 5; height: 1; color: "#000000" }
          Rectangle { visible: !row.expanded; x: 4; y: 2; width: 1; height: 5; color: "#000000" }
          MouseArea {
            anchors.fill: parent
            anchors.margins: -3
            onClicked: row.expanded ? tree.collapse(row.index) : tree.expand(row.index)
          }
        }
        Image {
          id: icon
          x: row.indent + 14
          anchors.verticalCenter: parent.verticalCenter
          width: 16
          height: 16
          sourceSize.width: 32
          sourceSize.height: 32
          smooth: true
          mipmap: true
          source: row.icon
        }
        Rectangle {
          x: label.x - 2
          y: 1
          width: label.implicitWidth + 4
          height: parent.height - 2
          color: Xp.selection
          visible: row.current
        }
        XpText {
          id: label
          x: icon.x + 16 + 5
          height: parent.height
          text: row.name
          elide: Text.ElideNone
          color: row.current ? Xp.selectionText : "#000000"
        }
        MouseArea {
          x: icon.x
          width: label.x + label.implicitWidth + 2 - icon.x
          height: parent.height
          onClicked: tree.explorer.navigate(row.path)
          onDoubleClicked: if (row.expandable) (row.expanded ? tree.collapse(row.index) : tree.expand(row.index))
        }
      }
    }
    WheelHandler {
      target: null
      onWheel: function(event) {
        vbar.step(-(event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 54))
      }
    }
    XpScrollBar {
      id: vbar
      target: list
      anchors.right: parent.right
    }
  }
}
