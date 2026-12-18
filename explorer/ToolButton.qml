import QtQuick
import "Xp.js" as Xp

// An XP toolbar button: a 24 px icon, an optional label on its right, and an
// optional drop-down arrow beside it. Flat until the pointer is over it, then
// raised in a rounded beige frame; pressed (or "checked") it looks sunk in.
Item {
  id: button

  property url icon
  property url disabledIcon
  property int iconSize: 24
  property string text: ""
  property bool dropdown: false
  property bool dropdownOnly: false     // the whole button opens the menu (Views)
  property bool enabledState: true
  property bool checked: false
  property string tip: ""
  signal clicked()
  signal dropdownClicked()

  readonly property int mainWidth: 6 + iconSize + (text !== "" ? 4 + label.implicitWidth + 2 : 0) + 6
  readonly property int arrowWidth: dropdown ? 14 : 0
  width: mainWidth + arrowWidth
  height: 32

  readonly property bool hovered: (mainMouse.containsMouse || arrowMouse.containsMouse) && enabledState
  readonly property bool mainDown: (mainMouse.pressed || (dropdownOnly && arrowMouse.pressed)) && enabledState
  readonly property bool arrowDown: arrowMouse.pressed && enabledState

  function frameColors(down) {
    return down ? [Xp.buttonDownTop, Xp.buttonDownBottom, Xp.buttonDownBorder]
                : [Xp.buttonHoverTop, Xp.buttonHoverBottom, Xp.buttonHoverBorder]
  }

  // Frame for the main part (or the whole button when it has no separate arrow).
  Rectangle {
    id: mainFrame
    x: 0
    y: 0
    width: button.dropdownOnly ? button.width : button.mainWidth
    height: button.height
    radius: 3
    visible: button.hovered || button.mainDown || button.checked
    readonly property var c: button.frameColors(button.mainDown || button.checked)
    border.color: c[2]
    gradient: Gradient {
      GradientStop { position: 0.0; color: mainFrame.c[0] }
      GradientStop { position: 1.0; color: mainFrame.c[1] }
    }
  }
  // Frame for the arrow part.
  Rectangle {
    id: arrowFrame
    x: button.mainWidth - 1
    width: button.arrowWidth + 1
    height: button.height
    radius: 3
    visible: button.dropdown && !button.dropdownOnly && (button.hovered || button.arrowDown)
    readonly property var c: button.frameColors(button.arrowDown)
    border.color: c[2]
    gradient: Gradient {
      GradientStop { position: 0.0; color: arrowFrame.c[0] }
      GradientStop { position: 1.0; color: arrowFrame.c[1] }
    }
  }

  Image {
    id: image
    x: 6 + (button.mainDown || button.checked ? 1 : 0)
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.mainDown || button.checked ? 1 : 0
    width: button.iconSize
    height: button.iconSize
    sourceSize.width: button.iconSize * 2
    sourceSize.height: button.iconSize * 2
    smooth: true
    mipmap: true
    source: !button.enabledState && button.disabledIcon != "" ? button.disabledIcon : button.icon
    opacity: !button.enabledState && button.disabledIcon == "" ? 0.4 : 1
  }

  XpText {
    id: label
    visible: button.text !== ""
    x: image.x + button.iconSize + 4
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: image.anchors.verticalCenterOffset
    text: button.text
    color: button.enabledState ? "#000000" : "#ACA899"
    elide: Text.ElideNone
  }

  Image {
    visible: button.dropdown
    x: button.mainWidth + (button.arrowWidth - 7) / 2 + (button.arrowDown ? 1 : 0)
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.arrowDown ? 1 : 0
    source: "assets/arrow-down.svg"
    sourceSize.width: 7
    sourceSize.height: 4
    opacity: button.enabledState ? 1 : 0.35
  }

  MouseArea {
    id: mainMouse
    x: 0
    width: button.dropdownOnly ? 0 : button.mainWidth
    height: button.height
    hoverEnabled: true
    enabled: button.enabledState && !button.dropdownOnly
    onClicked: button.clicked()
  }
  MouseArea {
    id: arrowMouse
    x: button.dropdownOnly ? 0 : button.mainWidth
    width: button.dropdownOnly ? button.width : button.arrowWidth
    height: button.height
    hoverEnabled: true
    enabled: button.enabledState && (button.dropdown || button.dropdownOnly)
    onClicked: button.dropdownClicked()
  }
}
