import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.Commons
import "Luna.js" as Luna

// "Turn off computer" and "Log Off": the screen behind fades to grey, and a
// small dialog offers the choices, as XP did.
PanelWindow {
  id: win

  property var host: null
  property bool open: false
  property string mode: "turnoff"   // "turnoff" | "logoff"

  visible: open
  color: "transparent"
  anchors { left: true; right: true; top: true; bottom: true }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.namespace: "lunaxp-power-dialog"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  // The screen is captured once, a moment after opening so a Start menu
  // that was just closed is gone from it, then the dialog shows and the
  // capture fades to grey (0 in color, 1 fully grey) over about two seconds.
  property int phase: 0          // 0 waiting, 1 capturing, 2 shown
  property real grey: 0

  onOpenChanged: {
    grey = 0
    greyIn.stop()
    phase = 0
    if (open) settle.restart()
  }
  Timer {
    id: settle
    interval: 150
    onTriggered: { win.phase = 1; fallback.restart() }
  }
  Timer {
    id: fallback
    interval: 800
    onTriggered: win.show()
  }
  function show() {
    if (!win.open || win.phase === 2) return
    fallback.stop()
    win.phase = 2
    greyIn.restart()
  }

  NumberAnimation on grey {
    id: greyIn
    running: false
    from: 0
    to: 1
    duration: Style.duration(1800)
    easing.type: Easing.OutCubic
  }

  ScreencopyView {
    id: capture
    anchors.fill: parent
    captureSource: win.open && win.phase >= 1 ? win.screen : null
    live: false
    visible: false
    onHasContentChanged: if (hasContent) win.show()
  }

  MultiEffect {
    anchors.fill: parent
    source: capture
    visible: capture.hasContent && win.phase === 2
    saturation: -win.grey
    brightness: -0.08 * win.grey
  }

  // Without a capture, a plain dim stands in.
  Rectangle {
    anchors.fill: parent
    visible: !capture.hasContent && win.phase === 2
    color: "#000000"
    opacity: 0.35 * win.grey
  }

  Item {
    anchors.fill: parent
    focus: win.open
    Keys.onEscapePressed: win.host.closeDialog()

    MouseArea { anchors.fill: parent }

    Rectangle {
      id: dialog
      width: 314
      height: 200
      anchors.centerIn: parent
      visible: win.phase === 2
      color: "#0A2A87"
      border.color: "#08236E"

      // Title band.
      Rectangle {
        id: top
        x: 1
        y: 1
        width: parent.width - 2
        height: 46
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#0D3BAE" }
          GradientStop { position: 1.0; color: "#0A2C8C" }
        }
        Text {
          textFormat: Text.PlainText
          x: 12
          anchors.verticalCenter: parent.verticalCenter
          text: win.mode === "logoff" ? "Log Off" : "Turn off computer"
          font.family: Luna.fontTitle
          font.pixelSize: 19
          color: "#FFFFFF"
        }
        Image {
          anchors.right: parent.right
          anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          source: Qt.resolvedUrl("assets/start-logo.png")
          width: 32
          height: 32
          sourceSize.width: 64
          sourceSize.height: 64
        }
      }

      // Choices.
      Rectangle {
        id: middle
        x: 1
        y: top.y + top.height
        width: parent.width - 2
        height: 108
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#5D80E2" }
          GradientStop { position: 0.5; color: "#5274DA" }
          GradientStop { position: 1.0; color: "#4664CC" }
        }
        Rectangle {
          width: parent.width
          height: 2
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "#5D80E2" }
            GradientStop { position: 0.3; color: "#B0C6F6" }
            GradientStop { position: 0.7; color: "#B0C6F6" }
            GradientStop { position: 1.0; color: "#5D80E2" }
          }
        }

        Row {
          anchors.centerIn: parent
          spacing: win.mode === "logoff" ? 64 : 34

          Repeater {
            model: win.mode === "logoff"
              ? [{ label: "Switch User", icon: "switchuser", action: "switch" },
                 { label: "Log Off", icon: "logoff", action: "logoff" }]
              : [{ label: "Stand By", icon: "standby", action: "standby" },
                 { label: "Turn Off", icon: "turnoff", action: "turnoff" },
                 { label: "Restart", icon: "restart", action: "restart" }]

            delegate: Item {
              id: choice
              required property var modelData
              width: 64
              height: 64

              Image {
                id: choiceIcon
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                source: Qt.resolvedUrl("assets/" + choice.modelData.icon + ".svg")
                width: 33
                height: 33
                sourceSize.width: 66
                sourceSize.height: 66
                opacity: choiceMouse.containsMouse ? 1.0 : 0.92
                scale: choiceMouse.pressed ? 0.95 : 1
              }
              LunaText {
                anchors.horizontalCenter: parent.horizontalCenter
                y: choiceIcon.height + 6
                text: choice.modelData.label
                color: "#FFFFFF"
                elide: Text.ElideNone
                font.underline: choiceMouse.containsMouse
              }
              MouseArea {
                id: choiceMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  var action = choice.modelData.action
                  if (action === "standby") win.host.standBy()
                  else if (action === "turnoff") win.host.turnOff()
                  else if (action === "restart") win.host.restart()
                  else if (action === "logoff") win.host.logOff()
                  else if (action === "switch") win.host.switchUser()
                }
              }
            }
          }
        }
      }

      // Cancel band.
      Rectangle {
        x: 1
        y: middle.y + middle.height
        width: parent.width - 2
        height: parent.height - y - 1
        gradient: Gradient {
          GradientStop { position: 0.0; color: "#0A2C8C" }
          GradientStop { position: 1.0; color: "#0D3BAE" }
        }
        XpButton {
          anchors.right: parent.right
          anchors.rightMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          text: "Cancel"
          isDefault: true
          onClicked: win.host.closeDialog()
        }
      }
    }
  }
}
