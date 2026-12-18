import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "Luna.js" as Luna

// The Run box, in a Luna window frame, above the Start button. Enter runs
// what was typed (a command, a path, or a URL), Esc cancels.
PanelWindow {
  id: win

  property var host: null
  property bool open: false

  visible: open && !!screen
  color: "transparent"
  anchors { left: true; bottom: true }
  margins { left: 4; bottom: 4 }
  implicitWidth: 347 + 4
  implicitHeight: 179 + 4
  exclusionMode: ExclusionMode.Normal
  WlrLayershell.namespace: "lunaxp-run"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

  property string lastCommand: ""
  FileView {
    id: history
    path: win.host ? win.host.stateDir + "/run-history" : ""
    printErrors: false
    atomicWrites: true
    onLoaded: win.lastCommand = text().split("\n")[0] || ""
  }

  onOpenChanged: {
    if (!open) return
    input.text = win.lastCommand
    input.selectAll()
    input.forceActiveFocus()
  }

  function accept() {
    var command = input.text.trim()
    if (command.length === 0) return
    win.lastCommand = command
    history.setText(command + "\n")
    win.host.runCommand(command)
    win.host.closeDialog()
  }

  Process {
    id: browse
    command: ["bash", "-c", "command -v zenity >/dev/null && zenity --file-selection --title=Browse 2>/dev/null"]
    stdout: SplitParser {
      onRead: function(line) { if (String(line).length > 0) input.text = "\"" + String(line) + "\"" }
    }
  }

  // Drop shadow.
  Rectangle {
    x: 4
    y: 4
    width: frame.width
    height: frame.height
    color: "#000000"
    opacity: 0.25
    topLeftRadius: 8
    topRightRadius: 8
  }

  // Frame: Luna-blue border, rounded top corners.
  Rectangle {
    id: frame
    width: 347
    height: 179
    color: Luna.windowFrame
    topLeftRadius: 8
    topRightRadius: 8

    Fill {
      id: caption
      x: 0
      y: 0
      width: parent.width
      height: 30
      stopList: Luna.captionStops
      topLeftRadius: 8
      topRightRadius: 8

      Text {
        textFormat: Text.PlainText
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: 1
        text: "Run"
        font.family: Luna.fontTitle
        font.pixelSize: Luna.fontSizeTitle
        font.bold: true
        color: "#0A1E5E"
        opacity: 0.6
      }
      Text {
        textFormat: Text.PlainText
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: "Run"
        font.family: Luna.fontTitle
        font.pixelSize: Luna.fontSizeTitle
        font.bold: true
        color: "#FFFFFF"
      }

      // Close button.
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
        Text {
          anchors.centerIn: parent
          text: "\u2715"
          color: "#FFFFFF"
          font.pixelSize: 13
          font.bold: true
        }
        MouseArea {
          id: closeMouse
          anchors.fill: parent
          hoverEnabled: true
          onClicked: win.host.closeDialog()
        }
      }
    }

    // Client area: the 3D face.
    Rectangle {
      id: client
      x: 3
      y: caption.height
      width: parent.width - 6
      height: parent.height - caption.height - 3
      color: Luna.face

      Image {
        x: 12
        y: 14
        source: Qt.resolvedUrl("assets/tango/application-x-executable.svg")
        width: 32
        height: 32
        sourceSize.width: 64
        sourceSize.height: 64
      }

      LunaText {
        x: 56
        y: 14
        width: client.width - 56 - 12
        wrapMode: Text.WordWrap
        elide: Text.ElideNone
        text: "Type the name of a program, folder, document, or Internet resource, and it will be opened for you."
      }

      LunaText {
        x: 12
        y: 70
        height: 21
        text: "Open:"
      }

      Rectangle {
        x: 56
        y: 70
        width: client.width - 56 - 12
        height: 21
        color: "#FFFFFF"
        border.color: "#7F9DB9"

        TextInput {
          id: input
          anchors.fill: parent
          anchors.leftMargin: 3
          anchors.rightMargin: 3
          verticalAlignment: TextInput.AlignVCenter
          font.family: Luna.fontUi
          font.pixelSize: Luna.fontSize
          renderType: Text.NativeRendering
          selectByMouse: true
          selectionColor: Luna.menuHighlight
          selectedTextColor: "#FFFFFF"
          color: "#000000"
          clip: true
          focus: win.open
          Keys.onReturnPressed: win.accept()
          Keys.onEnterPressed: win.accept()
          Keys.onEscapePressed: win.host.closeDialog()
        }
      }

      Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        spacing: 6

        XpButton {
          text: "OK"
          isDefault: true
          enabledState: input.text.trim().length > 0
          onClicked: win.accept()
        }
        XpButton {
          text: "Cancel"
          onClicked: win.host.closeDialog()
        }
        XpButton {
          text: "Browse..."
          onClicked: browse.running = true
        }
      }
    }
  }
}
