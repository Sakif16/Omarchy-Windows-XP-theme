import QtQuick
import "Xp.js" as Xp

// The blue task pane on the left. groups:
//   [{ title, links: [{ text, icon, action }] },
//    { title: "Details", details: { title, lines: [...], image } }]
// Measured from XP: 12 px left margin, 185 px groups, 25 px headers, 20 px
// link rows, 15 px between groups.
Item {
  id: pane

  property var groups: []
  property var collapsed: ({})

  function toggle(title) {
    var next = Object.assign({}, pane.collapsed)
    next[title] = !next[title]
    pane.collapsed = next
  }

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0.0; color: Xp.paneTop }
      GradientStop { position: 1.0; color: Xp.paneBottom }
    }
  }
  Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: Xp.paneEdge }

  Flickable {
    id: flick
    anchors.fill: parent
    anchors.rightMargin: 1
    contentWidth: width
    contentHeight: column.height + 24
    boundsBehavior: Flickable.StopAtBounds
    clip: true

    Column {
      id: column
      x: 12
      y: 12
      width: flick.width - 12 - 11
      spacing: 15

      Repeater {
        model: pane.groups
        delegate: Item {
          id: group
          required property var modelData
          readonly property bool isCollapsed: !!pane.collapsed[modelData.title]
          width: column.width
          height: header.height + bodyClip.height

          // Header: rounded top corners, white fading to pale blue on the right.
          Rectangle {
            id: header
            width: parent.width
            height: 25
            topLeftRadius: 3
            topRightRadius: 3
            gradient: Gradient {
              orientation: Gradient.Horizontal
              GradientStop { position: 0.0; color: Xp.groupHeaderLeft }
              GradientStop { position: 0.45; color: Xp.groupHeaderLeft }
              GradientStop { position: 1.0; color: Xp.groupHeaderRight }
            }
            XpText {
              textFormat: Text.PlainText
              x: 13
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - x - 26
              text: group.modelData.title
              font.family: Xp.font
              font.pixelSize: Xp.fontSizeHeader
              font.bold: true
              renderType: Text.NativeRendering
              elide: Text.ElideRight
              color: headerMouse.containsMouse ? Xp.groupTitleHover : Xp.groupTitle
            }
            Image {
              anchors.right: parent.right
              anchors.rightMargin: 3
              anchors.verticalCenter: parent.verticalCenter
              source: (group.isCollapsed ? "assets/expand" : "assets/collapse") + (headerMouse.containsMouse ? "-hover.svg" : ".svg")
              sourceSize.width: 19
              sourceSize.height: 19
            }
            MouseArea {
              id: headerMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: pane.toggle(group.modelData.title)
            }
          }

          Item {
            id: bodyClip
            y: header.height
            width: parent.width
            height: group.isCollapsed ? 0 : body.height
            clip: true
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            opacity: group.isCollapsed ? 0 : 1
            Behavior on opacity { NumberAnimation { duration: 160 } }

            Rectangle {
              id: body
              width: parent.width
              height: content.height + 7 + 9 + 1
              color: Xp.groupBody
              border.color: Xp.groupBorder
              border.width: 1
              // The white edge runs down the sides and along the bottom only.
              Rectangle { x: 1; width: parent.width - 2; height: 1; color: Xp.groupBody }

              Column {
                id: content
                x: 13
                y: 7
                width: parent.width - 13 - 10

                // Links.
                Repeater {
                  model: group.modelData.links || []
                  delegate: Item {
                    id: linkRow
                    required property var modelData
                    width: content.width
                    height: Math.max(20, linkText.implicitHeight + 4)
                    readonly property bool usable: modelData.enabled !== false
                    Image {
                      y: 2
                      width: 16
                      height: 16
                      sourceSize.width: 32
                      sourceSize.height: 32
                      smooth: true
                      mipmap: true
                      source: linkRow.modelData.icon || ""
                      opacity: linkRow.usable ? 1 : 0.5
                    }
                    Text {
                      id: linkText
                      textFormat: Text.PlainText
                      x: 22
                      y: 3
                      width: parent.width - x
                      text: linkRow.modelData.text
                      wrapMode: Text.Wrap
                      font.family: Xp.font
                      font.pixelSize: Xp.fontSize
                      font.underline: linkMouse.containsMouse && linkRow.usable
                      renderType: Text.NativeRendering
                      color: !linkRow.usable ? "#7E8EB8" : (linkMouse.containsMouse ? Xp.linkHover : Xp.link)
                    }
                    MouseArea {
                      id: linkMouse
                      x: 0
                      width: linkText.x + Math.min(linkText.width, linkText.contentWidth)
                      height: parent.height
                      hoverEnabled: true
                      enabled: linkRow.usable
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (typeof linkRow.modelData.action === "function") linkRow.modelData.action()
                    }
                  }
                }

                // Details: name in bold, then plain lines, with an optional preview.
                Column {
                  visible: !!group.modelData.details
                  width: content.width - 2
                  spacing: 0
                  Image {
                    visible: !!(group.modelData.details && group.modelData.details.image)
                    width: Math.min(parent.width, 150)
                    height: visible ? Math.min(150, implicitHeight > 0 ? implicitHeight * width / Math.max(1, implicitWidth) : 0) : 0
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize.width: 300
                    source: group.modelData.details && group.modelData.details.image ? group.modelData.details.image : ""
                  }
                  Item { width: 1; height: group.modelData.details && group.modelData.details.image ? 6 : 0 }
                  XpText {
                    textFormat: Text.PlainText
                    width: parent.width
                    text: group.modelData.details ? group.modelData.details.title : ""
                    wrapMode: Text.WrapAnywhere
                    font.family: Xp.font
                    font.pixelSize: Xp.fontSize
                    font.bold: true
                    renderType: Text.NativeRendering
                  }
                  Repeater {
                    model: group.modelData.details ? group.modelData.details.lines : []
                    delegate: Text {
                      required property var modelData
                      textFormat: Text.PlainText
                      width: parent.width
                      topPadding: 2
                      text: modelData
                      wrapMode: Text.Wrap
                      font.family: Xp.font
                      font.pixelSize: Xp.fontSize
                      renderType: Text.NativeRendering
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
