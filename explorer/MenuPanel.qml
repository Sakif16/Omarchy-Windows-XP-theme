import QtQuick
import "Xp.js" as Xp

// One XP flat menu: white, a #ACA899 hairline, a soft shadow, 18 px rows
// highlighted in #316AC5. Items:
//   { text, shortcut, enabled, checked, radio, bold, icon, indent, items: [...], action: function }
//   { separator: true }
// Opens its submenus beside itself, through the same file.
Item {
  id: panel

  property var items: []
  property Item host: null
  property Item bounds: parent
  property real wantX: 0
  property real wantY: 0
  property real flipX: 0          // where a submenu goes when there is no room on the right
  // An item marked current: true starts highlighted, as the address list does.
  property int hoverIndex: {
    for (var i = 0; i < items.length; i++) if (items[i] && items[i].current) return i
    return -1
  }
  property int openIndex: -1

  readonly property int rowHeight: 18
  // Text starts after the check column, or after an icon and its indent.
  function textOffset(item) {
    if (!item) return 21
    var indent = (item.indent || 0) * 12
    return item.icon ? 3 + indent + 16 + 6 : 21 + indent
  }
  readonly property int separatorHeight: 7

  function itemEnabled(item) { return !!item && !item.separator && item.enabled !== false }

  FontMetrics { id: normal; font.family: Xp.font; font.pixelSize: Xp.fontSize }
  FontMetrics { id: bold; font.family: Xp.font; font.pixelSize: Xp.fontSize; font.bold: true }

  readonly property int contentWidth: {
    var widest = 0
    var shortcut = 0
    for (var i = 0; i < panel.items.length; i++) {
      var it = panel.items[i]
      if (!it || it.separator) continue
      widest = Math.max(widest, Math.ceil((it.bold ? bold : normal).advanceWidth(String(it.text || ""))) + panel.textOffset(it) - 21)
      if (it.shortcut) shortcut = Math.max(shortcut, Math.ceil(normal.advanceWidth(String(it.shortcut))))
    }
    return 21 + widest + (shortcut > 0 ? 24 + shortcut : 0) + 30
  }
  readonly property int contentHeight: {
    var h = 0
    for (var i = 0; i < panel.items.length; i++) h += panel.items[i] && panel.items[i].separator ? panel.separatorHeight : panel.rowHeight
    return h
  }

  width: Math.max(120, contentWidth) + 6
  height: contentHeight + 6

  // Stay inside the window: shift left, or open to the left of the parent.
  x: {
    var limit = panel.bounds ? panel.bounds.width : 10000
    if (panel.wantX + panel.width <= limit - 2) return panel.wantX
    if (panel.flipX > 0 && panel.flipX - panel.width >= 0) return panel.flipX - panel.width
    return Math.max(0, limit - panel.width - 2)
  }
  y: {
    var limit = panel.bounds ? panel.bounds.height : 10000
    if (panel.wantY + panel.height <= limit - 2) return panel.wantY
    return Math.max(0, limit - panel.height - 2)
  }

  // Shadow, then the menu.
  Rectangle { x: 3; y: 3; width: panel.width; height: panel.height; color: "#000000"; opacity: 0.12 }
  Rectangle { x: 2; y: 2; width: panel.width; height: panel.height; color: "#000000"; opacity: 0.10 }
  Rectangle {
    anchors.fill: parent
    color: Xp.menuBackground
    border.color: Xp.menuBorder
    border.width: 1
  }

  Column {
    id: column
    x: 3
    y: 3
    width: panel.width - 6

    Repeater {
      model: panel.items
      delegate: Item {
        id: row
        required property var modelData
        required property int index
        readonly property bool isSeparator: !!modelData && !!modelData.separator
        readonly property bool active: panel.itemEnabled(modelData)
        readonly property bool lit: active && (panel.hoverIndex === index || panel.openIndex === index)
        width: column.width
        height: isSeparator ? panel.separatorHeight : panel.rowHeight

        Rectangle {
          visible: row.isSeparator
          x: 1; width: parent.width - 2; height: 1
          anchors.verticalCenter: parent.verticalCenter
          color: Xp.menuBorder
        }

        Rectangle {
          anchors.fill: parent
          visible: row.lit
          color: Xp.selection
        }

        Image {
          visible: !row.isSeparator && !!row.modelData.icon
          x: 3 + (row.modelData && row.modelData.indent ? row.modelData.indent * 12 : 0)
          anchors.verticalCenter: parent.verticalCenter
          width: 16
          height: 16
          sourceSize.width: 32
          sourceSize.height: 32
          smooth: true
          mipmap: true
          source: !row.isSeparator && row.modelData.icon ? row.modelData.icon : ""
        }
        Image {
          visible: !row.isSeparator && !!row.modelData.checked && !row.modelData.icon
          anchors.verticalCenter: parent.verticalCenter
          x: row.modelData && row.modelData.radio ? 7 : 5
          source: !row.modelData || !row.modelData.checked ? ""
                  : (row.modelData.radio ? (row.lit ? "assets/bullet-white.svg" : "assets/bullet.svg")
                                         : (row.lit ? "assets/check-white.svg" : "assets/check.svg"))
          sourceSize.width: row.modelData && row.modelData.radio ? 6 : 9
          sourceSize.height: row.modelData && row.modelData.radio ? 6 : 9
        }

        XpText {
          visible: !row.isSeparator
          x: panel.textOffset(row.modelData)
          anchors.verticalCenter: parent.verticalCenter
          text: row.isSeparator ? "" : String(row.modelData.text || "")
          font.bold: !row.isSeparator && !!row.modelData.bold
          color: !row.active ? Xp.menuDisabled : (row.lit ? Xp.selectionText : "#000000")
          elide: Text.ElideNone
        }

        XpText {
          visible: !row.isSeparator && !!row.modelData.shortcut
          anchors.right: parent.right
          anchors.rightMargin: 17
          anchors.verticalCenter: parent.verticalCenter
          text: row.isSeparator ? "" : String(row.modelData.shortcut || "")
          color: !row.active ? Xp.menuDisabled : (row.lit ? Xp.selectionText : "#000000")
          elide: Text.ElideNone
        }

        Image {
          visible: !row.isSeparator && !!row.modelData.items
          anchors.right: parent.right
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          source: row.lit ? "assets/menu-arrow-white.svg" : "assets/menu-arrow.svg"
          sourceSize.width: 4
          sourceSize.height: 7
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          enabled: !row.isSeparator
          onEntered: {
            panel.hoverIndex = row.index
            if (row.modelData && row.modelData.items && row.active) submenuTimer.restart()
            else { submenuTimer.stop(); if (panel.openIndex !== row.index) closeTimer.restart() }
          }
          onExited: if (panel.hoverIndex === row.index) panel.hoverIndex = -1
          onClicked: {
            if (!row.active) return
            if (row.modelData.items) { panel.openIndex = row.index; return }
            if (panel.host) panel.host.activate(row.modelData)
          }
        }
      }
    }
  }

  Timer {
    id: submenuTimer
    interval: 300
    onTriggered: {
      var item = panel.items[panel.hoverIndex]
      if (item && item.items && panel.itemEnabled(item)) panel.openIndex = panel.hoverIndex
    }
  }
  Timer {
    id: closeTimer
    interval: 300
    onTriggered: if (panel.hoverIndex !== panel.openIndex) panel.openIndex = -1
  }

  function rowY(index) {
    var y = 3
    for (var i = 0; i < index; i++) y += panel.items[i] && panel.items[i].separator ? panel.separatorHeight : panel.rowHeight
    return y
  }

  // The open submenu, positioned in the menu layer's coordinates.
  Loader {
    id: child
    active: panel.openIndex >= 0 && !!panel.items[panel.openIndex] && !!panel.items[panel.openIndex].items
    parent: panel.host ? panel.host : panel
    z: 10
    source: "MenuPanel.qml"
    onLoaded: {
      item.host = Qt.binding(function() { return panel.host })
      item.bounds = Qt.binding(function() { return panel.host })
      item.items = Qt.binding(function() { return panel.openIndex >= 0 && panel.items[panel.openIndex] ? panel.items[panel.openIndex].items : [] })
      item.wantX = Qt.binding(function() { return panel.x + panel.width - 3 })
      item.flipX = Qt.binding(function() { return panel.x + 3 })
      item.wantY = Qt.binding(function() { return panel.y + panel.rowY(panel.openIndex) - 3 })
    }
  }
}
