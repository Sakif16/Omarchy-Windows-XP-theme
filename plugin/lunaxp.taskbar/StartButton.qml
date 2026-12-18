import QtQuick
import "Luna.js" as Luna

// The green Start button: square on the left, rounded on the right.
Item {
  id: button

  property bool pressedDown: false
  signal clicked()

  implicitWidth: 99
  width: implicitWidth

  readonly property bool sunk: pressedDown || mouse.pressed

  Fill {
    id: body
    anchors.fill: parent
    stopList: button.sunk ? Luna.startPressedStops : (mouse.containsMouse ? Luna.startHoverStops : Luna.startStops)
    topLeftRadius: 0
    bottomLeftRadius: 0
    topRightRadius: 10
    bottomRightRadius: 10
  }

  // Dark rim on the rounded side and a light inner glow along the top.
  Rectangle {
    anchors.fill: parent
    color: "transparent"
    border.color: "#1C5A1A"
    border.width: 1
    opacity: 0.7
    topLeftRadius: 0
    bottomLeftRadius: 0
    topRightRadius: 10
    bottomRightRadius: 10
  }
  Rectangle {
    x: 0
    y: 1
    width: parent.width - 8
    height: 1
    color: "#FFFFFF"
    opacity: button.sunk ? 0 : 0.35
  }

  Image {
    id: logo
    source: Qt.resolvedUrl("assets/start-logo.png")
    width: 22
    height: 22
    sourceSize.width: 44
    sourceSize.height: 44
    smooth: true
    mipmap: true
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.sunk ? 1 : 0
    x: 8 + (button.sunk ? 1 : 0)
  }

  Text {
    id: shadow
    textFormat: Text.PlainText
    text: "start"
    font.family: Luna.fontTitle
    font.pixelSize: 19
    font.bold: true
    font.italic: true
    color: "#163F14"
    opacity: 0.85
    x: label.x + 1
    y: label.y + 1
  }
  Text {
    id: label
    textFormat: Text.PlainText
    text: "start"
    font.family: Luna.fontTitle
    font.pixelSize: 19
    font.bold: true
    font.italic: true
    color: "#FFFFFF"
    x: logo.x + logo.width + 5
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: button.sunk ? 0 : -1
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    onClicked: button.clicked()
  }
}
