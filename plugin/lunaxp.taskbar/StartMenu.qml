import QtQuick
import Quickshell
import Quickshell.Wayland
import "Luna.js" as Luna
import "Apps.js" as Apps

// The Start menu. A transparent overlay over the screen above the taskbar:
// the menu sits in its bottom-left corner, and a click anywhere else closes
// it, as on XP.
PanelWindow {
  id: win

  property var host: null
  property bool open: false

  visible: open
  color: "transparent"
  anchors {
    left: true
    right: true
    top: true
    bottom: true
  }
  exclusionMode: ExclusionMode.Normal
  WlrLayershell.namespace: "lunaxp-start-menu"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  // Which flyout is out: "", "programs", "recent".
  property string flyout: ""
  onOpenChanged: if (!open) flyout = ""

  // The All Programs tree as cascade items.
  readonly property var programItems: {
    var tree = host ? host.programs : { folders: [], loose: [] }
    function app(entry) {
      return { kind: "app", name: entry.name, icons: [entry.icon], entry: entry }
    }
    var items = []
    for (var f = 0; f < tree.folders.length; f++) {
      items.push({ kind: "folder", name: tree.folders[f].name, items: tree.folders[f].apps.map(app) })
    }
    for (var l = 0; l < tree.loose.length; l++) items.push(app(tree.loose[l]))
    return items
  }

  readonly property var recentItems: {
    var list = host ? host.recent : []
    if (list.length === 0) return [{ kind: "empty", name: "(Empty)" }]
    return list.map(function(url) {
      return { kind: "file", name: Apps.fileName(url), icons: [Apps.fileIcon(url)], path: Apps.localPath(url) }
    })
  }

  Item {
    id: surface
    anchors.fill: parent
    focus: win.open

    Keys.onEscapePressed: win.host.closeStart()

    MouseArea {
      anchors.fill: parent
      onClicked: win.host.closeStart()
    }

    // ------------------------------------------------------------- menu
    Item {
      id: menu
      width: 380
      height: header.height + body.height + footer.height
      x: 0
      y: parent.height - height

      // Drop shadow on the right.
      Rectangle {
        x: 3
        y: 6
        width: parent.width
        height: parent.height - 6
        color: "#000000"
        opacity: 0.28
        topRightRadius: 7
      }

      Rectangle {
        anchors.fill: parent
        color: Luna.menuFrame
        topLeftRadius: 7
        topRightRadius: 7
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
      }

      // ---------------------------------------------------------- header
      Fill {
        id: header
        width: parent.width
        height: 62
        stopList: Luna.menuHeaderStops
        topLeftRadius: 7
        topRightRadius: 7

        Rectangle {
          x: 4
          y: 1
          width: parent.width - 8
          height: 1
          color: "#FFFFFF"
          opacity: 0.35
        }

        Rectangle {
          id: picture
          x: 6
          anchors.verticalCenter: parent.verticalCenter
          width: 52
          height: 52
          radius: 3
          color: "#D6E4F7"
          border.color: "#FFFFFF"
          border.width: 1

          Image {
            id: face
            anchors.fill: parent
            anchors.margins: 2
            source: win.host.faceSource
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 96
            sourceSize.height: 96
            asynchronous: true
          }
        }

        Text {
          textFormat: Text.PlainText
          text: win.host.userName
          font.family: Luna.fontTitle
          font.pixelSize: 18
          font.bold: true
          color: "#0B3B8C"
          opacity: 0.85
          x: picture.x + picture.width + 8 + 1
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: 1
        }
        Text {
          textFormat: Text.PlainText
          text: win.host.userName
          font.family: Luna.fontTitle
          font.pixelSize: 18
          font.bold: true
          color: "#FFFFFF"
          x: picture.x + picture.width + 8
          anchors.verticalCenter: parent.verticalCenter
        }
      }

      // ------------------------------------------------------------ body
      Item {
        id: body
        x: 2
        y: header.height
        width: parent.width - 4
        height: Math.max(leftTop.implicitHeight + leftBottom.implicitHeight, right.implicitHeight)

        // Left column: white, pinned and most-used programs.
        Rectangle {
          id: leftBg
          width: 190
          height: parent.height
          color: "#FFFFFF"
        }

        Column {
          id: leftTop
          width: leftBg.width
          topPadding: 6

          Repeater {
            model: win.host ? win.host.pinned : []
            delegate: BigItem {
              required property var modelData
              width: leftTop.width
              title: modelData.title
              subtitle: modelData.subtitle
              bold: true
              icons: [modelData.entry.icon]
              onActivated: { win.host.launch(modelData.entry); win.host.closeStart() }
              onHoveredChanged: if (hovered) win.flyout = ""
            }
          }

          Separator {
            width: leftTop.width
            visible: !!win.host && win.host.pinned.length > 0
          }

          Repeater {
            model: win.host ? win.host.frequent : []
            delegate: BigItem {
              required property var modelData
              width: leftTop.width
              title: modelData.name
              icons: [modelData.icon]
              onActivated: { win.host.launch(modelData); win.host.closeStart() }
              onHoveredChanged: if (hovered) win.flyout = ""
            }
          }

        }

        // All Programs stays at the bottom of the left column.
        Column {
          id: leftBottom
          width: leftBg.width
          anchors.bottom: parent.bottom
          bottomPadding: 4

          Separator { width: leftBottom.width }

          Item {
            id: allPrograms
            width: leftBottom.width
            height: 30

            readonly property bool lit: allMouse.containsMouse || win.flyout === "programs"

            Rectangle {
              anchors.fill: parent
              anchors.leftMargin: 4
              anchors.rightMargin: 4
              color: Luna.menuHighlight
              visible: allPrograms.lit
            }

            Row {
              anchors.centerIn: parent
              anchors.horizontalCenterOffset: 14
              spacing: 6

              LunaText {
                anchors.verticalCenter: parent.verticalCenter
                text: "All Programs"
                font.bold: true
                color: allPrograms.lit ? "#FFFFFF" : "#000000"
              }
              Image {
                anchors.verticalCenter: parent.verticalCenter
                source: Qt.resolvedUrl("assets/allprograms.svg")
                width: 20
                height: 20
                sourceSize.width: 40
                sourceSize.height: 40
              }
            }

            MouseArea {
              id: allMouse
              anchors.fill: parent
              hoverEnabled: true
              onEntered: programsDelay.restart()
              onExited: programsDelay.stop()
              onClicked: { programsDelay.stop(); win.flyout = "programs" }
            }

            Timer {
              id: programsDelay
              interval: 400
              onTriggered: win.flyout = "programs"
            }
          }
        }

        // Right column: light blue, places and system.
        Rectangle {
          x: leftBg.width
          width: parent.width - leftBg.width
          height: parent.height
          color: Luna.menuRight

          Rectangle {
            width: 1
            height: parent.height
            color: Luna.menuRightBorder
          }
        }

        Column {
          id: right
          x: leftBg.width + 1
          width: body.width - leftBg.width - 1
          topPadding: 6
          bottomPadding: 6

          RightItem {
            width: right.width; bold: true; title: "My Documents"
            iconSource: Qt.resolvedUrl("assets/my-documents.png")
            onActivated: { win.host.openPath(win.host.home + "/Documents"); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            id: recentItem
            width: right.width; bold: true; title: "My Recent Documents"; hasArrow: true
            lit: win.flyout === "recent"
            iconSource: Qt.resolvedUrl("assets/my-recent.png")
            onActivated: win.flyout = "recent"
            onHoveredChanged: if (hovered) recentDelay.restart(); else recentDelay.stop()
            Timer {
              id: recentDelay
              interval: 400
              onTriggered: win.flyout = "recent"
            }
          }
          RightItem {
            width: right.width; bold: true; title: "My Pictures"
            iconSource: Qt.resolvedUrl("assets/my-pictures.png")
            onActivated: { win.host.openPath(win.host.home + "/Pictures"); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; bold: true; title: "My Music"
            iconSource: Qt.resolvedUrl("assets/my-music.png")
            onActivated: { win.host.openPath(win.host.home + "/Music"); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; bold: true; title: "My Computer"
            iconSource: Qt.resolvedUrl("assets/tango/computer.svg")
            onActivated: { win.host.openPath("/", "computer:///"); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }

          RightSeparator { width: right.width }

          RightItem {
            width: right.width; title: "Control Panel"
            iconSource: Qt.resolvedUrl("assets/tango/preferences-system.svg")
            onActivated: { win.host.exec(["omarchy-menu", "summon", "setup"]); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; title: "Connect To"
            iconSource: Qt.resolvedUrl("assets/tango/network-workgroup.svg")
            onActivated: { win.host.exec(["omarchy-menu", "summon", "setup.network"]); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; title: "Printers and Faxes"
            iconSource: Qt.resolvedUrl("assets/tango/printer.svg")
            onActivated: {
              win.host.exec(["bash", "-c", "command -v system-config-printer >/dev/null && exec uwsm-app -- system-config-printer || exec xdg-open http://localhost:631/printers/"])
              win.host.closeStart()
            }
            onHoveredChanged: if (hovered) win.flyout = ""
          }

          RightSeparator { width: right.width }

          RightItem {
            width: right.width; title: "Help and Support"
            iconSource: Qt.resolvedUrl("assets/tango/help-browser.svg")
            onActivated: { win.host.exec(["omarchy-launch-manual"]); win.host.closeStart() }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; title: "Search"
            iconSource: Qt.resolvedUrl("assets/tango/system-search.svg")
            onActivated: { win.host.closeStart(); win.host.exec(["omarchy-shell", "omarchy.dock", "apps"]) }
            onHoveredChanged: if (hovered) win.flyout = ""
          }
          RightItem {
            width: right.width; title: "Run..."
            iconSource: Qt.resolvedUrl("assets/tango/application-x-executable.svg")
            onActivated: win.host.openDialog("run", win.screen)
            onHoveredChanged: if (hovered) win.flyout = ""
          }
        }
      }

      // ---------------------------------------------------------- footer
      Fill {
        id: footer
        y: header.height + body.height
        width: parent.width
        height: 40
        stopList: Luna.menuFooterStops

        Row {
          anchors.right: parent.right
          anchors.rightMargin: 6
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4

          FooterButton {
            title: "Log Off"
            iconSource: Qt.resolvedUrl("assets/footer-logoff.svg")
            onActivated: win.host.openDialog("logoff", win.screen)
          }
          FooterButton {
            title: "Turn Off Computer"
            iconSource: Qt.resolvedUrl("assets/footer-turnoff.svg")
            onActivated: win.host.openDialog("turnoff", win.screen)
          }
        }
      }

      // The orange rule under the header.
      Rectangle {
        y: header.height
        x: 2
        width: parent.width - 4
        height: 2
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.5; color: Luna.menuOrange }
          GradientStop { position: 1.0; color: "transparent" }
        }
      }
    }

    // ---------------------------------------------------------- flyouts
    Loader {
      active: win.flyout === "programs"
      sourceComponent: CascadeMenu {
        host: win.host
        items: win.programItems
        boundsWidth: surface.width
        boundsHeight: surface.height
        originX: menu.x + 2 + 188
        originY: menu.y + header.height + body.height - 2
        growUp: true
      }
    }

    Loader {
      active: win.flyout === "recent"
      sourceComponent: CascadeMenu {
        host: win.host
        items: win.recentItems
        boundsWidth: surface.width
        boundsHeight: surface.height
        originX: menu.x + menu.width - 4
        originY: menu.y + header.height + recentItem.y + 4
      }
    }
  }

  // ------------------------------------------------------------ pieces
  component BigItem: Item {
    id: big
    property string title: ""
    property string subtitle: ""
    property bool bold: false
    property var icons: []
    readonly property bool hovered: bigMouse.containsMouse
    signal activated()

    height: subtitle.length > 0 ? 40 : 38

    Rectangle {
      anchors.fill: parent
      anchors.leftMargin: 4
      anchors.rightMargin: 4
      color: Luna.menuHighlight
      visible: big.hovered
    }
    AppIcon {
      id: bigIcon
      size: 32
      names: big.icons
      x: 8
      anchors.verticalCenter: parent.verticalCenter
    }
    Column {
      anchors.left: bigIcon.right
      anchors.leftMargin: 6
      anchors.right: parent.right
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      spacing: 1
      LunaText {
        width: parent.width
        text: big.title
        font.bold: big.bold
        color: big.hovered ? "#FFFFFF" : "#000000"
      }
      LunaText {
        width: parent.width
        visible: big.subtitle.length > 0
        text: big.subtitle
        color: big.hovered ? "#FFFFFF" : "#7F7F7F"
      }
    }
    MouseArea {
      id: bigMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: big.activated()
    }
  }

  component RightItem: Item {
    id: item
    property string title: ""
    property bool bold: false
    property bool hasArrow: false
    property bool lit: false
    property url iconSource
    readonly property bool hovered: itemMouse.containsMouse
    readonly property bool highlighted: hovered || lit
    signal activated()

    height: 26

    Rectangle {
      anchors.fill: parent
      anchors.leftMargin: 4
      anchors.rightMargin: 4
      color: Luna.menuHighlight
      visible: item.highlighted
    }
    Image {
      id: itemIcon
      source: item.iconSource
      width: 24
      height: 24
      sourceSize.width: 48
      sourceSize.height: 48
      smooth: true
      mipmap: true
      x: 8
      anchors.verticalCenter: parent.verticalCenter
    }
    LunaText {
      anchors.left: itemIcon.right
      anchors.leftMargin: 6
      anchors.right: parent.right
      anchors.rightMargin: 16
      anchors.verticalCenter: parent.verticalCenter
      text: item.title
      font.bold: item.bold
      color: item.highlighted ? "#FFFFFF" : Luna.menuRightText
    }
    Image {
      visible: item.hasArrow
      source: Qt.resolvedUrl(item.highlighted ? "assets/menu-arrow-white.svg" : "assets/menu-arrow.svg")
      width: 4
      height: 7
      sourceSize.width: 8
      sourceSize.height: 14
      anchors.right: parent.right
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
    }
    MouseArea {
      id: itemMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: item.activated()
    }
  }

  component Separator: Item {
    height: 9
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      x: 8
      width: parent.width - 16
      height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: "#FFFFFF" }
        GradientStop { position: 0.5; color: Luna.menuSeparator }
        GradientStop { position: 1.0; color: "#FFFFFF" }
      }
    }
  }

  component RightSeparator: Item {
    height: 9
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      x: 10
      width: parent.width - 20
      height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: Luna.menuRight }
        GradientStop { position: 0.5; color: Luna.menuRightSeparator }
        GradientStop { position: 1.0; color: Luna.menuRight }
      }
    }
  }

  component FooterButton: Item {
    id: fb
    property string title: ""
    property url iconSource
    signal activated()

    width: fbRow.implicitWidth + 10
    height: 30

    Rectangle {
      anchors.fill: parent
      radius: 3
      color: "#FFFFFF"
      opacity: fbMouse.containsMouse ? 0.18 : 0
    }
    Row {
      id: fbRow
      x: 5
      anchors.verticalCenter: parent.verticalCenter
      spacing: 5
      Image {
        source: fb.iconSource
        width: 22
        height: 22
        sourceSize.width: 44
        sourceSize.height: 44
        anchors.verticalCenter: parent.verticalCenter
      }
      LunaText {
        anchors.verticalCenter: parent.verticalCenter
        text: fb.title
        color: "#FFFFFF"
      }
    }
    MouseArea {
      id: fbMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: fb.activated()
    }
  }
}
