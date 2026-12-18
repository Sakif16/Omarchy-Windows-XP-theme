import QtQuick
import "Xp.js" as Xp

// XP's Properties sheet, General tab. info:
//   { kind: "file"|"folder"|"drive"|"multi", name, icon, type, location,
//     size, files, folders, modified, accessed, readOnly, hidden,
//     fstype, used, free, capacity, loading }
XpDialog {
  id: sheet

  property var info: ({})
  signal finished()

  title: (info.name || "") + " Properties"
  dialogWidth: 365
  dialogHeight: info.kind === "drive" ? 440 : 420
  onCloseRequested: sheet.finished()

  readonly property bool isDrive: info.kind === "drive"

  // Tab strip.
  Rectangle {
    id: tab
    x: 7
    y: 7
    width: tabText.implicitWidth + 16
    height: 21
    color: "#FFFFFF"
    border.color: "#919B9C"
    topLeftRadius: 2
    topRightRadius: 2
    Rectangle { width: parent.width; height: 2; color: "#FF9C00"; topLeftRadius: 2; topRightRadius: 2 }
    XpText { id: tabText; anchors.centerIn: parent; text: "General" }
  }

  Rectangle {
    id: page
    x: 7
    y: tab.y + tab.height - 1
    width: parent.width - 14
    height: parent.height - y - 42
    color: "#FCFCFE"
    border.color: "#919B9C"
    // Join the tab to the page.
    Rectangle { x: 1; y: 0; width: tab.width - 2; height: 1; color: "#FFFFFF" }

    Column {
      x: 10
      y: 14
      width: parent.width - 20
      spacing: 0

      // Icon and name.
      Row {
        spacing: 14
        height: 40
        Image {
          width: 32
          height: 32
          sourceSize.width: 64
          sourceSize.height: 64
          smooth: true
          mipmap: true
          source: sheet.info.icon || ""
        }
        Rectangle {
          y: 5
          width: 220
          height: 21
          color: "#FFFFFF"
          border.color: Xp.fieldBorder
          XpText {
            x: 4
            width: parent.width - 8
            height: parent.height
            text: sheet.info.kind === "multi" ? sheet.info.name : (sheet.info.name || "")
          }
        }
      }

      component Rule: Item {
        width: parent ? parent.width : 0
        height: 13
        Rectangle { y: 6; width: parent.width; height: 1; color: "#D0D0BF" }
      }
      component Line: Item {
        property string label: ""
        property string value: ""
        width: parent ? parent.width : 0
        height: Math.max(19, valueText.implicitHeight + 6)
        XpText { y: 3; height: 13; text: parent.label; elide: Text.ElideNone }
        Text {
          id: valueText
          textFormat: Text.PlainText
          x: 90
          y: 3
          width: parent.width - x
          text: parent.value
          wrapMode: Text.WrapAnywhere
          maximumLineCount: 3
          elide: Text.ElideRight
          font.family: Xp.font
          font.pixelSize: Xp.fontSize
          renderType: Text.NativeRendering
        }
      }

      Rule {}

      // Files, folders and selections.
      Column {
        visible: !sheet.isDrive
        width: parent.width
        Line { label: sheet.info.kind === "file" ? "Type of file:" : "Type:"; value: sheet.info.type || "" }
        Line { label: "Location:"; value: sheet.info.location || "" }
        Line {
          label: "Size:"
          value: sheet.info.loading && sheet.info.size === undefined ? "Calculating..." : Xp.sizeLong(sheet.info.size)
        }
        Line {
          visible: sheet.info.kind !== "file"
          label: "Contains:"
          value: sheet.info.files === undefined ? (sheet.info.loading ? "Calculating..." : "")
                 : Xp.groupDigits(sheet.info.files) + " Files, " + Xp.groupDigits(sheet.info.folders) + " Folders"
        }
        Rule {}
        Line { visible: sheet.info.kind !== "multi"; label: "Modified:"; value: sheet.info.modified || "" }
        Line { visible: sheet.info.kind !== "multi"; label: "Accessed:"; value: sheet.info.accessed || "" }
        Rule { visible: sheet.info.kind !== "multi" }
        Item {
          width: parent.width
          height: 22
          XpText { y: 4; text: "Attributes:"; elide: Text.ElideNone }
          Row {
            x: 90
            y: 2
            spacing: 18
            XpCheck { text: "Read-only"; checked: !!sheet.info.readOnly; readOnly: true }
            XpCheck { text: "Hidden"; checked: !!sheet.info.hidden; readOnly: true }
          }
        }
      }

      // Drives: used and free space, and XP's pie.
      Column {
        visible: sheet.isDrive
        width: parent.width
        Line { label: "Type:"; value: sheet.info.type || "" }
        Line { label: "File system:"; value: sheet.info.fstype || "" }
        Rule {}
        component SpaceLine: Item {
          property color swatch
          property string label: ""
          property real bytes: -1
          width: parent ? parent.width : 0
          height: 20
          Rectangle { y: 4; width: 13; height: 13; color: parent.swatch; border.color: "#000000" }
          XpText { x: 20; y: 4; height: 13; text: parent.label; elide: Text.ElideNone }
          XpText { x: 110; y: 4; height: 13; width: 120; text: parent.bytes < 0 ? "" : Xp.groupDigits(parent.bytes) + " bytes"; elide: Text.ElideNone }
          XpText { x: 240; y: 4; height: 13; text: parent.bytes < 0 ? "" : Xp.sizeShort(parent.bytes); elide: Text.ElideNone }
        }
        SpaceLine { swatch: "#0000FF"; label: "Used space:"; bytes: sheet.info.used === undefined ? -1 : sheet.info.used }
        SpaceLine { swatch: "#FF00FF"; label: "Free space:"; bytes: sheet.info.free === undefined ? -1 : sheet.info.free }
        Rule {}
        SpaceLine { swatch: "transparent"; label: "Capacity:"; bytes: sheet.info.capacity === undefined ? -1 : sheet.info.capacity }
        Item { width: 1; height: 8 }
        Canvas {
          id: pie
          anchors.horizontalCenter: parent.horizontalCenter
          width: 150
          height: 80
          property real usedShare: sheet.info.capacity > 0 ? Math.max(0, Math.min(1, sheet.info.used / sheet.info.capacity)) : 0
          onUsedShareChanged: requestPaint()
          onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var cx = width / 2, cy = 28, rx = width / 2 - 2, ry = 25, depth = 14
            var usedEnd = usedShare * Math.PI * 2
            function px(a) { return cx + rx * Math.cos(a) }
            function py(a, d) { return cy + ry * Math.sin(a) + d }
            // The rim's front band between angles a0 and a1 (0..pi is the front).
            function band(a0, a1, color) {
              if (a1 <= a0) return
              ctx.fillStyle = color
              ctx.beginPath()
              var steps = 48, i, a
              for (i = 0; i <= steps; i++) { a = a0 + (a1 - a0) * i / steps; ctx.lineTo(px(a), py(a, 0)) }
              for (i = steps; i >= 0; i--) { a = a0 + (a1 - a0) * i / steps; ctx.lineTo(px(a), py(a, depth)) }
              ctx.closePath()
              ctx.fill()
            }
            band(0, Math.PI, "#800080")
            band(0, Math.min(usedEnd, Math.PI), "#000080")
            // Top: free space magenta, used space a blue slice from 3 o'clock.
            ctx.fillStyle = "#FF00FF"
            ctx.beginPath()
            ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2)
            ctx.fill()
            if (usedShare > 0) {
              ctx.fillStyle = "#0000FF"
              ctx.beginPath()
              ctx.moveTo(cx, cy)
              for (var i = 0; i <= 96; i++) { var a = usedEnd * i / 96; ctx.lineTo(px(a), py(a, 0)) }
              ctx.closePath()
              ctx.fill()
            }
            ctx.strokeStyle = "#000000"
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.ellipse(cx - rx, cy - ry, rx * 2, ry * 2)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(cx - rx, cy); ctx.lineTo(cx - rx, cy + depth)
            ctx.moveTo(cx + rx, cy); ctx.lineTo(cx + rx, cy + depth)
            ctx.stroke()
            ctx.beginPath()
            for (var j = 0; j <= 48; j++) { var b = Math.PI * j / 48; ctx.lineTo(px(b), py(b, depth)) }
            ctx.stroke()
          }
        }
        XpText {
          anchors.horizontalCenter: parent.horizontalCenter
          text: sheet.info.name || ""
          elide: Text.ElideNone
        }
      }
    }
  }

  Row {
    anchors.right: parent.right
    anchors.rightMargin: 7
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 9
    spacing: 6
    XpButton { text: "OK"; isDefault: true; onClicked: sheet.finished() }
    XpButton { text: "Cancel"; onClicked: sheet.finished() }
    XpButton { text: "Apply"; enabledState: false }
  }
  Keys.onReturnPressed: sheet.finished()
  Component.onCompleted: forceActiveFocus()
}
