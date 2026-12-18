import QtQuick
import QtQuick.Effects
import "Xp.js" as Xp

// The right-hand file list, in any of XP's five views. Rows come from the
// window's model (a FolderListModel, or a ListModel with the same roles for
// search results). Selection, renaming and actions live in the window
// (`explorer`); this draws them and reports clicks.
Item {
  id: view

  property var explorer
  property var model
  property string mode: "tiles"

  readonly property bool details: mode === "details"
  readonly property bool listFlow: mode === "list"

  readonly property int cellW: mode === "tiles" ? 252 : mode === "icons" ? 80 : mode === "thumbnails" ? 116 : 230
  readonly property int cellH: mode === "tiles" ? 56 : mode === "icons" ? 76 : mode === "thumbnails" ? 132 : 18
  readonly property int rowH: 17

  // Columns of the Details view; trash and search results add one.
  property var columns: explorer && explorer.location === Xp.TRASH
    ? [{ key: "name", title: "Name", width: 220 }, { key: "origin", title: "Original Location", width: 220 },
       { key: "size", title: "Size", width: 80, right: true }, { key: "type", title: "Type", width: 150 },
       { key: "modified", title: "Date Modified", width: 130 }]
    : explorer && explorer.location === Xp.SEARCH
    ? [{ key: "name", title: "Name", width: 220 }, { key: "folder", title: "In Folder", width: 220 },
       { key: "size", title: "Size", width: 80, right: true }, { key: "type", title: "Type", width: 150 },
       { key: "modified", title: "Date Modified", width: 130 }]
    : [{ key: "name", title: "Name", width: 240 }, { key: "size", title: "Size", width: 80, right: true },
       { key: "type", title: "Type", width: 160 }, { key: "modified", title: "Date Modified", width: 130 }]
  readonly property int columnsWidth: {
    var w = 0
    for (var i = 0; i < columns.length; i++) w += columns[i].width
    return w
  }
  function setColumnWidth(i, w) {
    var next = view.columns.slice()
    next[i] = Object.assign({}, next[i], { width: Math.max(30, Math.round(w)) })
    view.columns = next
  }

  // ------------------------------------------------------------ geometry
  readonly property Flickable flick: details ? list : grid
  readonly property int perLine: details ? 1
    : listFlow ? Math.max(1, Math.floor(grid.height / cellH))
    : Math.max(1, Math.floor(grid.width / cellW))

  // Rectangle of item i in content coordinates.
  function itemRect(i) {
    if (details) return { x: 0, y: i * rowH, w: view.columnsWidth, h: rowH }
    var a = Math.floor(i / view.perLine)
    var b = i % view.perLine
    return listFlow ? { x: a * cellW, y: b * cellH, w: cellW, h: cellH }
                    : { x: b * cellW, y: a * cellH, w: cellW, h: cellH }
  }
  function positionAt(i) {
    if (i < 0) return
    if (details) list.positionViewAtIndex(i, ListView.Contain)
    else grid.positionViewAtIndex(i, GridView.Contain)
  }
  // Index reached from `from` by an arrow key, or -1.
  function neighbor(from, key) {
    var n = view.model ? view.model.count : 0
    if (n === 0) return -1
    if (from < 0) return 0
    var step = 0
    if (details) {
      if (key === Qt.Key_Up) step = -1
      else if (key === Qt.Key_Down) step = 1
    } else if (listFlow) {
      if (key === Qt.Key_Up) step = -1
      else if (key === Qt.Key_Down) step = 1
      else if (key === Qt.Key_Left) step = -view.perLine
      else if (key === Qt.Key_Right) step = view.perLine
    } else {
      if (key === Qt.Key_Left) step = -1
      else if (key === Qt.Key_Right) step = 1
      else if (key === Qt.Key_Up) step = -view.perLine
      else if (key === Qt.Key_Down) step = view.perLine
    }
    if (key === Qt.Key_Home) return 0
    if (key === Qt.Key_End) return n - 1
    if (key === Qt.Key_PageDown) return Math.min(n - 1, from + view.perLine * Math.max(1, Math.floor((details ? list.height / rowH : 4))))
    if (key === Qt.Key_PageUp) return Math.max(0, from - view.perLine * Math.max(1, Math.floor((details ? list.height / rowH : 4))))
    var to = from + step
    return to < 0 || to >= n ? from : to
  }

  // ------------------------------------------------------ shared pieces
  component RenameField: Rectangle {
    id: renameBox
    property string original: ""
    property string path: ""
    color: "#FFFFFF"
    border.color: "#000000"
    border.width: 1
    TextInput {
      id: input
      anchors.fill: parent
      anchors.margins: 2
      font.family: Xp.font
      font.pixelSize: Xp.fontSize
      renderType: Text.NativeRendering
      selectByMouse: true
      selectionColor: Xp.selection
      selectedTextColor: Xp.selectionText
      clip: true
      verticalAlignment: TextInput.AlignVCenter
      property bool done: false
      Component.onCompleted: {
        text = renameBox.original
        // Select the name without its extension, as XP does.
        var dot = text.lastIndexOf(".")
        forceActiveFocus()
        if (dot > 0) select(0, dot); else selectAll()
      }
      Keys.onReturnPressed: { done = true; view.explorer.commitRename(renameBox.path, text) }
      Keys.onEnterPressed: { done = true; view.explorer.commitRename(renameBox.path, text) }
      Keys.onEscapePressed: { done = true; view.explorer.cancelRename() }
      onActiveFocusChanged: if (!activeFocus && !done) { done = true; view.explorer.commitRename(renameBox.path, text) }
    }
  }

  // Click handling shared by every delegate.
  component ItemMouse: MouseArea {
    property int itemIndex: -1
    property string itemPath: ""
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onPressed: function(mouse) {
      view.forceActiveFocus()
      view.explorer.itemPressed(itemIndex, itemPath, mouse.modifiers, mouse.button)
      if (mouse.button === Qt.RightButton) {
        var p = mapToItem(view.explorer.overlay, mouse.x, mouse.y)
        view.explorer.contextMenuAt(p.x, p.y)
      }
    }
    onReleased: function(mouse) {
      if (mouse.button === Qt.LeftButton) view.explorer.itemReleased(itemIndex, itemPath, mouse.modifiers)
    }
    onDoubleClicked: function(mouse) {
      if (mouse.button === Qt.LeftButton) view.explorer.openIndex(itemIndex)
    }
  }

  // An icon, tinted blue while selected, ghosted while cut.
  component ItemIcon: Image {
    property bool selected: false
    property bool ghost: false
    smooth: true
    mipmap: true
    asynchronous: true
    fillMode: Image.PreserveAspectFit
    opacity: ghost ? 0.5 : 1
    layer.enabled: selected
    layer.effect: MultiEffect {
      colorization: 0.5
      colorizationColor: Xp.selection
    }
  }

  // ---------------------------------------------------------- delegates
  Component {
    id: tileDelegate
    Item {
      id: cell
      required property int index
      required property string fileName
      required property string filePath
      required property bool fileIsDir
      required property var fileSize
      readonly property bool selected: view.explorer.selectionVersion >= 0 && view.explorer.isSelected(filePath)
      readonly property bool renaming: view.explorer.renamingPath === filePath
      readonly property bool ghost: view.explorer.isCut(filePath)
      width: view.cellW
      height: view.cellH

      ItemIcon {
        id: icon
        x: 16
        y: (cell.height - 48) / 2
        width: 48
        height: 48
        sourceSize.width: 96
        sourceSize.height: 96
        source: view.explorer.iconFor(cell.fileName, cell.filePath, cell.fileIsDir)
        selected: cell.selected
        ghost: cell.ghost
      }
      Rectangle {
        x: lines.x - 2
        y: lines.y - 1
        width: lines.width + 4
        height: lines.height + 2
        color: Xp.selection
        visible: cell.selected && !cell.renaming
      }
      Column {
        id: lines
        x: 66
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(cell.width - x - 6, Math.max(nameText.implicitWidth, typeText.implicitWidth, sizeText.visible ? sizeText.implicitWidth : 0))
        opacity: cell.ghost ? 0.6 : 1
        XpText {
          id: nameText
          width: parent.width
          text: view.explorer.displayNameFor(cell.fileName, cell.fileIsDir)
          color: cell.selected ? Xp.selectionText : "#000000"
          opacity: cell.renaming ? 0 : 1
        }
        XpText {
          id: typeText
          width: parent.width
          text: view.explorer.typeFor(cell.fileName, cell.fileIsDir)
          color: cell.selected ? Xp.selectionText : Xp.textGray
        }
        XpText {
          id: sizeText
          width: parent.width
          visible: !cell.fileIsDir
          text: Xp.sizeShort(Number(cell.fileSize))
          color: cell.selected ? Xp.selectionText : Xp.textGray
        }
      }
      ItemMouse {
        x: icon.x
        width: Math.max(lines.x + lines.width, 120) - icon.x
        height: parent.height
        itemIndex: cell.index
        itemPath: cell.filePath
      }
      Loader {
        active: cell.renaming
        x: lines.x - 3
        y: lines.y - 3
        width: Math.max(140, nameText.implicitWidth + 30)
        height: 19
        sourceComponent: RenameField { original: cell.fileName; path: cell.filePath }
      }
    }
  }

  Component {
    id: iconDelegate
    Item {
      id: cell
      required property int index
      required property string fileName
      required property string filePath
      required property bool fileIsDir
      readonly property bool selected: view.explorer.selectionVersion >= 0 && view.explorer.isSelected(filePath)
      readonly property bool renaming: view.explorer.renamingPath === filePath
      readonly property bool ghost: view.explorer.isCut(filePath)
      readonly property bool thumbs: view.mode === "thumbnails"
      readonly property bool showImage: thumbs && !fileIsDir && Xp.isImage(fileName)
      width: view.cellW
      height: view.cellH

      // Thumbnails: a framed 96 px square; Icons: a 32 px icon.
      Rectangle {
        id: frame
        visible: cell.thumbs
        x: (cell.width - 96) / 2
        y: 4
        width: 96
        height: 96
        color: "#FFFFFF"
        border.color: cell.selected ? Xp.selection : "#D4D0C8"
        border.width: cell.selected ? 2 : 1
      }
      ItemIcon {
        id: icon
        readonly property int size: cell.thumbs ? (cell.showImage ? 90 : 48) : 32
        x: (cell.width - size) / 2
        y: cell.thumbs ? frame.y + (96 - size) / 2 : 3
        width: size
        height: size
        sourceSize.width: cell.showImage ? 192 : size * 2
        sourceSize.height: cell.showImage ? 192 : size * 2
        source: cell.showImage ? view.explorer.fileUrl(cell.filePath) : view.explorer.iconFor(cell.fileName, cell.filePath, cell.fileIsDir)
        selected: cell.selected && !cell.showImage
        ghost: cell.ghost
        cache: !cell.showImage
      }
      Rectangle {
        x: label.x + (label.width - label.contentWidth) / 2 - 2
        y: label.y - 1
        width: label.contentWidth + 4
        height: label.contentHeight + 2
        color: Xp.selection
        visible: cell.selected && !cell.renaming
      }
      Text {
        id: label
        textFormat: Text.PlainText
        x: 2
        y: cell.thumbs ? frame.y + 96 + 4 : 3 + 32 + 4
        width: cell.width - 4
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: cell.thumbs ? 1 : (cell.selected ? 4 : 2)
        elide: Text.ElideRight
        font.family: Xp.font
        font.pixelSize: Xp.fontSize
        renderType: Text.NativeRendering
        color: cell.selected ? Xp.selectionText : "#000000"
        text: view.explorer.displayNameFor(cell.fileName, cell.fileIsDir)
        opacity: cell.renaming ? 0 : (cell.ghost ? 0.6 : 1)
      }
      ItemMouse {
        x: 2
        width: cell.width - 4
        height: label.y + label.contentHeight + 2
        itemIndex: cell.index
        itemPath: cell.filePath
      }
      Loader {
        active: cell.renaming
        x: 0
        y: label.y - 3
        width: cell.width
        height: 19
        sourceComponent: RenameField { original: cell.fileName; path: cell.filePath }
      }
    }
  }

  Component {
    id: listDelegate
    Item {
      id: cell
      required property int index
      required property string fileName
      required property string filePath
      required property bool fileIsDir
      readonly property bool selected: view.explorer.selectionVersion >= 0 && view.explorer.isSelected(filePath)
      readonly property bool renaming: view.explorer.renamingPath === filePath
      readonly property bool ghost: view.explorer.isCut(filePath)
      width: view.cellW
      height: view.cellH

      ItemIcon {
        id: icon
        x: 2
        y: 1
        width: 16
        height: 16
        sourceSize.width: 32
        sourceSize.height: 32
        source: view.explorer.iconFor(cell.fileName, cell.filePath, cell.fileIsDir)
        selected: cell.selected
        ghost: cell.ghost
      }
      Rectangle {
        x: label.x - 2
        y: 1
        width: Math.min(label.implicitWidth, label.width) + 4
        height: cell.height - 2
        color: Xp.selection
        visible: cell.selected && !cell.renaming
      }
      XpText {
        id: label
        x: 22
        width: cell.width - x - 8
        height: cell.height
        text: view.explorer.displayNameFor(cell.fileName, cell.fileIsDir)
        color: cell.selected ? Xp.selectionText : "#000000"
        opacity: cell.renaming ? 0 : (cell.ghost ? 0.6 : 1)
      }
      ItemMouse {
        width: label.x + Math.min(label.implicitWidth, label.width) + 4
        height: cell.height
        itemIndex: cell.index
        itemPath: cell.filePath
      }
      Loader {
        active: cell.renaming
        x: label.x - 3
        y: 0
        width: Math.max(140, label.implicitWidth + 30)
        height: cell.height
        sourceComponent: RenameField { original: cell.fileName; path: cell.filePath }
      }
    }
  }

  Component {
    id: detailsDelegate
    Item {
      id: row
      required property int index
      required property string fileName
      required property string filePath
      required property bool fileIsDir
      required property var fileSize
      required property var fileModified
      readonly property bool selected: view.explorer.selectionVersion >= 0 && view.explorer.isSelected(filePath)
      readonly property bool renaming: view.explorer.renamingPath === filePath
      readonly property bool ghost: view.explorer.isCut(filePath)
      width: Math.max(view.columnsWidth, list.width)
      height: view.rowH

      function cellText(key) {
        if (key === "size") return row.fileIsDir ? "" : Xp.sizeKB(Number(row.fileSize))
        if (key === "type") return view.explorer.typeFor(row.fileName, row.fileIsDir)
        if (key === "modified") return Xp.formatDate(row.fileModified)
        if (key === "origin") return Xp.parentOf(view.explorer.originFor(row.fileName))
        if (key === "folder") return Xp.parentOf(row.filePath)
        return ""
      }

      Row {
        height: parent.height
        Repeater {
          model: view.columns
          delegate: Item {
            id: column
            required property var modelData
            required property int index
            width: modelData.width
            height: row.height
            clip: true

            // Name column: icon and the name, highlighted when selected.
            ItemIcon {
              visible: column.modelData.key === "name"
              x: 3
              y: 0
              width: 16
              height: 16
              sourceSize.width: 32
              sourceSize.height: 32
              source: column.modelData.key === "name" ? view.explorer.iconFor(row.fileName, row.filePath, row.fileIsDir) : ""
              selected: row.selected
              ghost: row.ghost
            }
            Rectangle {
              visible: column.modelData.key === "name" && row.selected && !row.renaming
              x: nameText.x - 2
              y: 0
              width: Math.min(nameText.implicitWidth, nameText.width) + 4
              height: row.height
              color: Xp.selection
            }
            XpText {
              id: nameText
              visible: column.modelData.key === "name"
              x: 23
              width: column.width - x - 4
              height: row.height
              text: column.modelData.key === "name" ? view.explorer.displayNameFor(row.fileName, row.fileIsDir) : ""
              color: row.selected ? Xp.selectionText : "#000000"
              opacity: row.renaming ? 0 : (row.ghost ? 0.6 : 1)
            }
            ItemMouse {
              visible: column.modelData.key === "name"
              width: nameText.x + Math.min(nameText.implicitWidth, nameText.width) + 4
              height: row.height
              itemIndex: row.index
              itemPath: row.filePath
            }
            Loader {
              active: column.modelData.key === "name" && row.renaming
              x: nameText.x - 3
              width: Math.max(140, nameText.implicitWidth + 30)
              height: row.height
              sourceComponent: RenameField { original: row.fileName; path: row.filePath }
            }

            XpText {
              visible: column.modelData.key !== "name"
              x: 6
              width: column.width - 12
              height: row.height
              horizontalAlignment: column.modelData.right ? Text.AlignRight : Text.AlignLeft
              text: column.modelData.key !== "name" ? row.cellText(column.modelData.key) : ""
              opacity: row.ghost ? 0.6 : 1
            }
          }
        }
      }
    }
  }

  // ------------------------------------------------------------- views
  Rectangle { anchors.fill: parent; color: Xp.contentBackground }

  GridView {
    id: grid
    visible: !view.details
    anchors.fill: parent
    anchors.rightMargin: vbar.visible ? vbar.width : 0
    anchors.bottomMargin: hbar.visible ? hbar.height : 0
    model: view.details ? null : view.model
    cellWidth: view.cellW
    cellHeight: view.cellH
    flow: view.listFlow ? GridView.FlowTopToBottom : GridView.FlowLeftToRight
    leftMargin: 3
    topMargin: view.mode === "tiles" ? 6 : 4
    rightMargin: 3
    bottomMargin: 4
    interactive: false
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    reuseItems: true
    cacheBuffer: 400
    delegate: view.mode === "tiles" ? tileDelegate : view.mode === "list" ? listDelegate : iconDelegate
  }

  // Details: the column header, then the rows.
  Item {
    id: header
    visible: view.details
    width: parent.width
    height: 19
    clip: true
    z: 2
    Rectangle {
      anchors.fill: parent
      gradient: Gradient {
        GradientStop { position: 0.0; color: Xp.headerTop }
        GradientStop { position: 0.8; color: "#F8F8F3" }
        GradientStop { position: 1.0; color: Xp.headerBottom }
      }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Xp.headerRule }
    Row {
      x: -list.contentX
      height: parent.height
      Repeater {
        model: view.columns
        delegate: Item {
          id: head
          required property var modelData
          required property int index
          width: modelData.width
          height: header.height
          readonly property bool sorted: view.explorer.sortKey === modelData.key
          Rectangle {
            anchors.fill: parent
            anchors.bottomMargin: 1
            visible: headMouse.pressed
            color: "#DEDCD1"
          }
          // Luna: an orange bar under the column the pointer is over.
          Rectangle {
            visible: headMouse.containsMouse && !headMouse.pressed
            anchors.bottom: parent.bottom
            width: parent.width
            height: 3
            color: "#F9B119"
          }
          XpText {
            x: 6 + (headMouse.pressed ? 1 : 0)
            width: parent.width - 12
            height: parent.height
            text: head.modelData.title
            horizontalAlignment: head.modelData.right ? Text.AlignRight : Text.AlignLeft
          }
          // Etched divider at the right edge, draggable to resize.
          Rectangle { anchors.right: parent.right; anchors.rightMargin: 1; y: 4; width: 1; height: parent.height - 8; color: "#C7C5B2" }
          Rectangle { anchors.right: parent.right; y: 4; width: 1; height: parent.height - 8; color: "#FFFFFF" }
          MouseArea {
            id: headMouse
            anchors.fill: parent
            anchors.rightMargin: 4
            hoverEnabled: true
            onClicked: view.explorer.sortBy(head.modelData.key)
          }
          MouseArea {
            anchors.right: parent.right
            anchors.rightMargin: -3
            width: 7
            height: parent.height
            cursorShape: Qt.SplitHCursor
            property real startX: 0
            property real startWidth: 0
            onPressed: function(mouse) { startX = mapToItem(view, mouse.x, 0).x; startWidth = head.width }
            onPositionChanged: function(mouse) {
              if (pressed) view.setColumnWidth(head.index, startWidth + mapToItem(view, mouse.x, 0).x - startX)
            }
          }
        }
      }
    }
  }

  ListView {
    id: list
    visible: view.details
    anchors.fill: parent
    anchors.topMargin: header.height
    anchors.rightMargin: vbar.visible ? vbar.width : 0
    anchors.bottomMargin: hbar.visible ? hbar.height : 0
    model: view.details ? view.model : null
    contentWidth: view.columnsWidth
    flickableDirection: Flickable.HorizontalAndVerticalFlick
    interactive: false
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    reuseItems: true
    cacheBuffer: 400
    topMargin: 1
    delegate: detailsDelegate
  }

  // Empty space: clears the selection, opens the background menu, and
  // draws XP's translucent blue selection rectangle.
  MouseArea {
    id: background
    parent: view.flick
    anchors.fill: parent
    z: -1
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    property point start
    property bool dragging: false
    property var baseSelection: []
    onPressed: function(mouse) {
      view.forceActiveFocus()
      start = Qt.point(mouse.x + view.flick.contentX, mouse.y + view.flick.contentY)
      dragging = false
      view.explorer.backgroundPressed(mouse.modifiers, mouse.button)
      baseSelection = (mouse.modifiers & Qt.ControlModifier) ? view.explorer.selectedPaths() : []
      if (mouse.button === Qt.RightButton) {
        var p = mapToItem(view.explorer.overlay, mouse.x, mouse.y)
        view.explorer.contextMenuAt(p.x, p.y)
      }
    }
    onPositionChanged: function(mouse) {
      if (!pressed || !(pressedButtons & Qt.LeftButton)) return
      var now = Qt.point(mouse.x + view.flick.contentX, mouse.y + view.flick.contentY)
      if (!dragging && Math.abs(now.x - start.x) + Math.abs(now.y - start.y) < 4) return
      dragging = true
      band.x0 = Math.min(start.x, now.x); band.y0 = Math.min(start.y, now.y)
      band.x1 = Math.max(start.x, now.x); band.y1 = Math.max(start.y, now.y)
      view.selectInBand(baseSelection)
      autoScroll.edgeY = mouse.y < 8 ? -1 : (mouse.y > height - 8 ? 1 : 0)
      autoScroll.edgeX = mouse.x < 8 ? -1 : (mouse.x > width - 8 ? 1 : 0)
      autoScroll.running = autoScroll.edgeX !== 0 || autoScroll.edgeY !== 0
    }
    onReleased: { dragging = false; autoScroll.running = false }
  }
  Timer {
    id: autoScroll
    property int edgeX: 0
    property int edgeY: 0
    interval: 30
    repeat: true
    onTriggered: {
      if (edgeY !== 0) vbar.step(edgeY * 12)
      if (edgeX !== 0) hbar.step(edgeX * 12)
    }
  }

  // The band, in content coordinates, drawn over the items.
  QtObject {
    id: band
    property real x0: 0
    property real y0: 0
    property real x1: 0
    property real y1: 0
  }
  Rectangle {
    visible: background.dragging
    parent: view.flick.contentItem
    z: 100
    x: band.x0 - (view.details ? 0 : 0)
    y: band.y0
    width: band.x1 - band.x0
    height: band.y1 - band.y0
    color: Qt.rgba(0.20, 0.42, 0.77, 0.25)
    border.color: Xp.selection
  }

  function selectInBand(base) {
    var n = view.model ? view.model.count : 0
    if (n === 0) return
    var picked = base.slice()
    // Only the rows/columns the band crosses need checking.
    var first = 0
    var last = n - 1
    if (view.details) {
      first = Math.max(0, Math.floor(band.y0 / view.rowH))
      last = Math.min(n - 1, Math.floor(band.y1 / view.rowH))
    } else {
      var lineSize = view.listFlow ? view.cellW : view.cellH
      var lo = view.listFlow ? band.x0 : band.y0
      var hi = view.listFlow ? band.x1 : band.y1
      first = Math.max(0, Math.floor(lo / lineSize) * view.perLine)
      last = Math.min(n - 1, (Math.floor(hi / lineSize) + 1) * view.perLine - 1)
    }
    for (var i = first; i <= last; i++) {
      var r = view.itemRect(i)
      // Details: only the name column counts, as in XP.
      var w = view.details ? Math.min(r.w, view.columns[0].width) : r.w
      if (r.x < band.x1 && r.x + w > band.x0 && r.y < band.y1 && r.y + r.h > band.y0) {
        var path = view.explorer.pathAt(i)
        if (picked.indexOf(path) === -1) picked.push(path)
      }
    }
    view.explorer.setSelection(picked)
  }

  WheelHandler {
    target: null
    onWheel: function(event) {
      var dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 48
      var dx = event.pixelDelta.x !== 0 ? event.pixelDelta.x : event.angleDelta.x / 120 * 48
      if (view.listFlow) hbar.step(-(dy !== 0 ? dy : dx))
      else {
        if (dy !== 0) vbar.step(-dy)
        if (dx !== 0) hbar.step(-dx)
      }
    }
  }

  XpScrollBar {
    id: vbar
    target: view.flick
    anchors.right: parent.right
    y: view.details ? header.height : 0
    height: parent.height - y - (hbar.visible ? hbar.height : 0)
  }
  XpScrollBar {
    id: hbar
    target: view.flick
    horizontal: true
    anchors.bottom: parent.bottom
    width: parent.width - (vbar.visible ? vbar.width : 0)
  }
}
