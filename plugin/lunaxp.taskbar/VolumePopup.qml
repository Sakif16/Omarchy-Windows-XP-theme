import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "Luna.js" as Luna

// The tray volume control: a small panel with a vertical slider and Mute.
PanelWindow {
  id: win

  property var host: null
  property bool open: false
  property real anchorX: 0

  visible: open && !!screen
  color: "transparent"
  anchors { left: true; right: true; top: true; bottom: true }
  exclusionMode: ExclusionMode.Normal
  WlrLayershell.namespace: "lunaxp-volume"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  readonly property var sink: Pipewire.defaultAudioSink
  PwObjectTracker { objects: win.sink ? [win.sink] : [] }
  readonly property bool ready: !!sink && !!sink.audio

  Item {
    anchors.fill: parent
    focus: win.open
    Keys.onEscapePressed: win.host.volumeScreen = null

    MouseArea {
      anchors.fill: parent
      onClicked: win.host.volumeScreen = null
    }

    Rectangle {
      id: card
      width: 74
      height: 150
      x: Math.max(0, Math.min(parent.width - width, win.anchorX - width / 2))
      y: parent.height - height - 2
      color: Luna.face
      border.color: "#ACA899"
      border.width: 1

      MouseArea { anchors.fill: parent }

      LunaText {
        id: title
        anchors.horizontalCenter: parent.horizontalCenter
        y: 6
        text: "Volume"
      }

      // Track, ticks and thumb.
      Item {
        id: slider
        anchors.horizontalCenter: parent.horizontalCenter
        y: title.y + title.height + 8
        width: 30
        height: 86

        readonly property real level: win.ready ? win.sink.audio.volume : 0

        Repeater {
          model: 11
          Rectangle {
            required property int index
            x: 0
            y: 5 + index * ((slider.height - 10) / 10)
            width: 4
            height: 1
            color: "#ACA899"
          }
        }
        Rectangle {
          x: 13
          y: 2
          width: 4
          height: slider.height - 4
          color: "#F4F3EE"
          border.color: "#9D9C99"
          border.width: 1
        }
        Rectangle {
          id: thumb
          x: 5
          width: 21
          height: 11
          radius: 2
          y: Math.round((1 - Math.max(0, Math.min(1, slider.level))) * (slider.height - height))
          border.color: "#8A8A8A"
          gradient: Gradient {
            GradientStop { position: 0.0; color: "#FFFFFF" }
            GradientStop { position: 0.7; color: "#F0EFE9" }
            GradientStop { position: 1.0; color: drag.containsMouse || drag.pressed ? "#F8B330" : "#21A121" }
          }
        }
        MouseArea {
          id: drag
          anchors.fill: parent
          hoverEnabled: true
          function setFrom(mouseY) {
            if (!win.ready) return
            var value = 1 - (mouseY - thumb.height / 2) / (slider.height - thumb.height)
            win.sink.audio.volume = Math.max(0, Math.min(1, value))
          }
          onPressed: function(event) { setFrom(event.y) }
          onPositionChanged: function(event) { if (pressed) setFrom(event.y) }
          onWheel: function(event) {
            if (!win.ready) return
            win.sink.audio.volume = Math.max(0, Math.min(1, win.sink.audio.volume + (event.angleDelta.y > 0 ? 0.05 : -0.05)))
          }
        }
      }

      // Mute check box.
      Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        spacing: 5

        Rectangle {
          width: 13
          height: 13
          anchors.verticalCenter: parent.verticalCenter
          border.color: "#1C5180"
          gradient: Gradient {
            GradientStop { position: 0.0; color: "#DCDCD7" }
            GradientStop { position: 1.0; color: "#FFFFFF" }
          }
          Text {
            anchors.centerIn: parent
            visible: win.ready && win.sink.audio.muted
            text: "\u2714"
            color: "#21A121"
            font.pixelSize: 11
            font.bold: true
          }
        }
        LunaText {
          anchors.verticalCenter: parent.verticalCenter
          text: "Mute"
        }
      }
      MouseArea {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 26
        onClicked: if (win.ready) win.sink.audio.muted = !win.sink.audio.muted
      }
    }
  }
}
