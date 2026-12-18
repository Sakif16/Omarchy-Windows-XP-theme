import QtQuick

// A 16 px notification-area icon with a delayed tooltip.
Item {
  id: icon

  property var names: []
  property string tip: ""
  // Local icons come from the bundled Tango set before the icon theme.
  property bool local: false

  signal leftClicked()
  signal middleClicked()
  signal rightClicked(Item item, real x, real y)
  signal wheeled(int delta)
  signal tipRequested(string text, Item item)
  signal tipDismissed()

  width: 16
  height: 16

  AppIcon {
    anchors.fill: parent
    size: 16
    names: icon.local
      ? icon.names.map(function(name) { return Qt.resolvedUrl("assets/tango/" + name + ".svg") })
      : icon.names
  }

  Timer {
    id: delay
    interval: 600
    onTriggered: if (mouse.containsMouse && icon.tip.length > 0) icon.tipRequested(icon.tip, icon)
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    anchors.margins: -3
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onEntered: delay.restart()
    onExited: { delay.stop(); icon.tipDismissed() }
    onPressed: { delay.stop(); icon.tipDismissed() }
    onClicked: function(event) {
      if (event.button === Qt.LeftButton) icon.leftClicked()
      else if (event.button === Qt.MiddleButton) icon.middleClicked()
      else icon.rightClicked(icon, event.x, event.y)
    }
    onWheel: function(event) { icon.wheeled(event.angleDelta.y) }
  }
}
