import QtQuick
import "Xp.js" as Xp

// The title strip of an Explorer bar (Folders, Search): its name and a small
// close button.
Rectangle {
  id: header

  property string title: ""
  signal closeRequested()

  height: 24
  color: Xp.face
  Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: "#ACA899" }

  XpText {
    x: 7
    height: parent.height
    text: header.title
    elide: Text.ElideNone
  }
  Rectangle {
    anchors.right: parent.right
    anchors.rightMargin: 4
    anchors.verticalCenter: parent.verticalCenter
    width: 16
    height: 16
    radius: 2
    color: closeMouse.containsMouse ? "#FFFFFF" : "transparent"
    border.color: closeMouse.containsMouse ? Xp.buttonHoverBorder : "transparent"
    Canvas {
      anchors.fill: parent
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.strokeStyle = "#000000"
        ctx.lineWidth = 1.5
        ctx.beginPath()
        ctx.moveTo(4.5, 4.5); ctx.lineTo(11.5, 11.5)
        ctx.moveTo(11.5, 4.5); ctx.lineTo(4.5, 11.5)
        ctx.stroke()
      }
    }
    MouseArea {
      id: closeMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: header.closeRequested()
    }
  }
}
