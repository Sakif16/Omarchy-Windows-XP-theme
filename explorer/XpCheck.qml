import QtQuick
import "Xp.js" as Xp

// A Luna check box: 13 px, blue-gray border, white-to-beige fill, green tick.
Item {
  id: check

  property string text: ""
  property bool checked: false
  property bool readOnly: false
  signal toggled(bool checked)

  implicitWidth: 13 + 5 + label.implicitWidth
  implicitHeight: 16
  width: implicitWidth
  height: implicitHeight

  Rectangle {
    id: box
    y: 1
    width: 13
    height: 13
    border.color: "#1C5180"
    gradient: Gradient {
      GradientStop { position: 0.0; color: mouse.pressed ? "#B0B0A7" : "#DCDCD7" }
      GradientStop { position: 1.0; color: "#FFFFFF" }
    }
    Canvas {
      anchors.fill: parent
      visible: check.checked
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.strokeStyle = "#21A121"
        ctx.lineWidth = 2
        ctx.beginPath()
        ctx.moveTo(3, 6); ctx.lineTo(5.5, 8.5); ctx.lineTo(10, 3.5)
        ctx.stroke()
      }
    }
  }
  XpText {
    id: label
    x: 18
    height: parent.height
    text: check.text
    elide: Text.ElideNone
  }
  MouseArea {
    id: mouse
    anchors.fill: parent
    enabled: !check.readOnly
    onClicked: { check.checked = !check.checked; check.toggled(check.checked) }
  }
}
