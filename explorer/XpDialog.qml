import QtQuick
import "Xp.js" as Xp

// A modal XP dialog inside the Explorer window: Luna caption with a red close
// button, a beige body, centered over the window. Everything behind it is
// blocked until it closes. Put the dialog's contents inside it.
Item {
  id: dlg

  property string title: ""
  property int dialogWidth: 360
  property int dialogHeight: 150
  default property alias content: body.data
  signal closeRequested()

  anchors.fill: parent
  z: 2000

  // Block the window behind the dialog.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.AllButtons
    hoverEnabled: true
    onWheel: function(wheel) { wheel.accepted = true }
  }

  Keys.onEscapePressed: dlg.closeRequested()

  Item {
    id: frameHolder
    width: dlg.dialogWidth
    height: dlg.dialogHeight
    x: Math.max(0, Math.round((dlg.width - width) / 2))
    y: Math.max(0, Math.round((dlg.height - height) / 2.4))

    // Shadow.
    Rectangle { x: 4; y: 4; width: parent.width; height: parent.height; radius: 8; color: "#000000"; opacity: 0.18 }

    Rectangle {
      id: frame
      anchors.fill: parent
      color: Xp.dialogFrame
      topLeftRadius: 8
      topRightRadius: 8

      Fill {
        id: caption
        width: parent.width
        height: 30
        stopList: Xp.captionStops
        topLeftRadius: 8
        topRightRadius: 8

        Text {
          textFormat: Text.PlainText
          x: 9
          anchors.verticalCenter: parent.verticalCenter
          anchors.verticalCenterOffset: 1
          width: closeButton.x - x - 6
          elide: Text.ElideRight
          text: dlg.title
          font.family: Xp.fontTitle
          font.pixelSize: Xp.fontSizeTitle
          font.bold: true
          color: "#0A1E5E"
          opacity: 0.6
        }
        Text {
          textFormat: Text.PlainText
          x: 8
          anchors.verticalCenter: parent.verticalCenter
          width: closeButton.x - x - 6
          elide: Text.ElideRight
          text: dlg.title
          font.family: Xp.fontTitle
          font.pixelSize: Xp.fontSizeTitle
          font.bold: true
          color: "#FFFFFF"
        }

        Rectangle {
          id: closeButton
          width: 21
          height: 21
          radius: 3
          anchors.right: parent.right
          anchors.rightMargin: 5
          anchors.verticalCenter: parent.verticalCenter
          border.color: "#FFFFFF"
          gradient: Gradient {
            GradientStop { position: 0.0; color: closeMouse.containsMouse ? "#F59A80" : "#E88B6E" }
            GradientStop { position: 0.5; color: closeMouse.containsMouse ? "#E8582F" : "#D8451C" }
            GradientStop { position: 1.0; color: closeMouse.containsMouse ? "#C93712" : "#B6300E" }
          }
          Canvas {
            anchors.fill: parent
            onPaint: {
              var ctx = getContext("2d")
              ctx.reset()
              ctx.strokeStyle = "#FFFFFF"
              ctx.lineWidth = 2
              ctx.beginPath()
              ctx.moveTo(6, 6); ctx.lineTo(15, 15)
              ctx.moveTo(15, 6); ctx.lineTo(6, 15)
              ctx.stroke()
            }
          }
          MouseArea {
            id: closeMouse
            anchors.fill: parent
            hoverEnabled: true
            onClicked: dlg.closeRequested()
          }
        }
      }

      Rectangle {
        id: body
        x: 3
        y: caption.height
        width: parent.width - 6
        height: parent.height - caption.height - 3
        color: Xp.face
      }
    }
  }
}
