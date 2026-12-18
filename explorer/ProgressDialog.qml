import QtQuick
import "Xp.js" as Xp

// "Copying..." / "Moving..." while a paste runs: what goes where, and XP's
// progress bar of green blocks (moving, since the total isn't known).
XpDialog {
  id: dlg

  property string verb: "Copying"
  property string what: ""
  property string from: ""
  property string to: ""
  signal cancel()

  title: verb + "..."
  dialogWidth: 380
  dialogHeight: 160
  onCloseRequested: dlg.cancel()

  Column {
    x: 12
    y: 12
    width: parent.width - 24
    spacing: 4
    XpText { width: parent.width; text: dlg.what }
    XpText { width: parent.width; text: "From '" + dlg.from + "' to '" + dlg.to + "'" }
    Item { width: 1; height: 6 }
    Rectangle {
      width: parent.width
      height: 15
      radius: 3
      color: "#FFFFFF"
      border.color: "#686868"
      clip: true
      Row {
        id: blocks
        x: 2
        y: 2
        spacing: 2
        Repeater {
          model: 6
          delegate: Rectangle {
            width: 8
            height: 11
            gradient: Gradient {
              GradientStop { position: 0.0; color: "#ACEDAD" }
              GradientStop { position: 0.4; color: "#2FC22F" }
              GradientStop { position: 1.0; color: "#29A629" }
            }
          }
        }
        NumberAnimation on x {
          from: -60
          to: 360
          duration: 1800
          loops: Animation.Infinite
          running: dlg.visible
        }
      }
    }
  }
  XpButton {
    anchors.right: parent.right
    anchors.rightMargin: 12
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 10
    text: "Cancel"
    onClicked: dlg.cancel()
  }
}
