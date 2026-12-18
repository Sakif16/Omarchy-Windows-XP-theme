import QtQuick
import "Luna.js" as Luna

// The Luna push button: 75 x 23, rounded 3 px, dark-blue hairline, an
// orange inner glow under the pointer and a blue one on the default button.
Item {
  id: button

  property string text: ""
  property bool isDefault: false
  property bool enabledState: true
  signal clicked()

  implicitWidth: Math.max(75, label.implicitWidth + 20)
  implicitHeight: 23
  width: implicitWidth
  height: implicitHeight

  readonly property bool hovered: mouse.containsMouse && enabledState
  readonly property bool down: mouse.pressed && enabledState

  Rectangle {
    anchors.fill: parent
    radius: 3
    border.color: button.enabledState ? Luna.buttonBorder : "#C9C7BA"
    border.width: 1
    gradient: Gradient {
      GradientStop { position: 0.0; color: button.down ? "#E6E5DE" : "#FFFFFF" }
      GradientStop { position: 0.85; color: button.down ? "#E3E2DA" : "#ECEBE6" }
      GradientStop { position: 1.0; color: button.down ? "#F1F1ED" : "#D6D0C5" }
    }
  }
  Rectangle {
    anchors.fill: parent
    anchors.margins: 1
    radius: 2
    color: "transparent"
    border.width: 2
    border.color: button.hovered ? "#F8B330" : "#98B8EA"
    visible: button.hovered || (button.isDefault && button.enabledState)
    opacity: 0.85
  }

  LunaText {
    id: label
    anchors.centerIn: parent
    anchors.horizontalCenterOffset: button.down ? 1 : 0
    anchors.verticalCenterOffset: button.down ? 1 : 0
    text: button.text
    color: button.enabledState ? "#000000" : "#ACA899"
    elide: Text.ElideNone
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: button.enabledState
    onClicked: button.clicked()
  }
}
