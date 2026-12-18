import QtQuick

// A Luna scroll bar for a Flickable: 17 px, pale track, rounded light-blue
// arrow buttons and thumb, with the thumb's grip lines in the middle.
// Hidden while everything fits.
Item {
  id: bar

  property Flickable target
  property bool horizontal: false
  readonly property int thickness: 17
  // Scroll range, margins included: a view with a top margin starts at a
  // negative contentY.
  readonly property real minPosition: !target ? 0 : (horizontal ? target.originX - target.leftMargin : target.originY - target.topMargin)
  readonly property real contentSize: !target ? 1 : (horizontal ? target.contentWidth + target.leftMargin + target.rightMargin
                                                                 : target.contentHeight + target.topMargin + target.bottomMargin)
  readonly property real viewSize: !target ? 1 : (horizontal ? target.width : target.height)
  readonly property bool needed: !!target && contentSize > viewSize + 0.5

  visible: needed
  width: horizontal ? (parent ? parent.width : 0) : thickness
  height: horizontal ? thickness : (parent ? parent.height : 0)

  readonly property real length: horizontal ? width : height
  readonly property real trackLength: Math.max(0, length - 2 * thickness)
  readonly property real position: !target ? 0 : (horizontal ? target.contentX : target.contentY) - minPosition
  readonly property real maxPosition: Math.max(0, contentSize - viewSize)
  readonly property real thumbLength: Math.max(Math.min(trackLength, 17), trackLength * viewSize / Math.max(1, contentSize))
  readonly property real thumbOffset: maxPosition <= 0 ? 0 : (trackLength - thumbLength) * Math.max(0, Math.min(1, position / maxPosition))

  function scrollTo(value) {
    if (!target) return
    var v = Math.max(0, Math.min(bar.maxPosition, value))
    if (horizontal) target.contentX = bar.minPosition + v
    else target.contentY = bar.minPosition + v
  }
  function step(delta) { bar.scrollTo(bar.position + delta) }

  // Track.
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      orientation: bar.horizontal ? Gradient.Vertical : Gradient.Horizontal
      GradientStop { position: 0.0; color: "#F3F1EC" }
      GradientStop { position: 1.0; color: "#FEFEFB" }
    }
  }
  MouseArea {
    anchors.fill: parent
    onPressed: function(mouse) {
      var at = bar.horizontal ? mouse.x : mouse.y
      var thumbStart = bar.thickness + bar.thumbOffset
      bar.pageDirection = at < thumbStart ? -1 : 1
      bar.step(bar.pageDirection * bar.viewSize * 0.9)
      pageRepeat.restart()
    }
    onReleased: pageRepeat.stop()
  }
  property int pageDirection: 0
  Timer {
    id: pageRepeat
    interval: 350
    repeat: true
    onTriggered: { interval = 60; bar.step(bar.pageDirection * bar.viewSize * 0.9) }
    onRunningChanged: if (!running) interval = 350
  }

  component Button: Rectangle {
    id: btn
    property int direction: 1
    property bool down: mouse.pressed
    width: bar.thickness
    height: bar.thickness
    radius: 2
    border.color: mouse.containsMouse ? "#A9C4F5" : "#C3D3FD"
    gradient: Gradient {
      GradientStop { position: 0.0; color: btn.down ? "#6E8EF1" : (mouse.containsMouse ? "#D9E5FD" : "#C8D9FE") }
      GradientStop { position: 1.0; color: btn.down ? "#8BA5F3" : (mouse.containsMouse ? "#BACEFB" : "#B3C9F9") }
    }
    Canvas {
      anchors.fill: parent
      property bool horizontal: bar.horizontal
      property int dir: btn.direction
      property color ink: btn.down ? "#FFFFFF" : "#4D6185"
      onInkChanged: requestPaint()
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.strokeStyle = ink
        ctx.lineWidth = 2
        ctx.beginPath()
        var c = width / 2
        if (!horizontal) {
          var y0 = dir < 0 ? c + 2 : c - 2
          var y1 = dir < 0 ? c - 2 : c + 2
          ctx.moveTo(c - 4, y0); ctx.lineTo(c, y1); ctx.lineTo(c + 4, y0)
        } else {
          var x0 = dir < 0 ? c + 2 : c - 2
          var x1 = dir < 0 ? c - 2 : c + 2
          ctx.moveTo(x0, c - 4); ctx.lineTo(x1, c); ctx.lineTo(x0, c + 4)
        }
        ctx.stroke()
      }
    }
    MouseArea {
      id: mouse
      anchors.fill: parent
      hoverEnabled: true
      onPressed: { bar.step(btn.direction * 16); stepRepeat.direction = btn.direction; stepRepeat.restart() }
      onReleased: stepRepeat.stop()
    }
  }
  Timer {
    id: stepRepeat
    property int direction: 1
    interval: 350
    repeat: true
    onTriggered: { interval = 40; bar.step(direction * 16) }
    onRunningChanged: if (!running) interval = 350
  }

  Button { direction: -1; x: 0; y: 0 }
  Button { direction: 1; x: bar.horizontal ? bar.width - bar.thickness : 0; y: bar.horizontal ? 0 : bar.height - bar.thickness }

  // Thumb.
  Rectangle {
    id: thumb
    x: bar.horizontal ? bar.thickness + bar.thumbOffset : 0
    y: bar.horizontal ? 0 : bar.thickness + bar.thumbOffset
    width: bar.horizontal ? bar.thumbLength : bar.thickness
    height: bar.horizontal ? bar.thickness : bar.thumbLength
    radius: 2
    border.color: thumbMouse.containsMouse || thumbMouse.pressed ? "#A9C4F5" : "#B6C9F6"
    gradient: Gradient {
      orientation: bar.horizontal ? Gradient.Vertical : Gradient.Horizontal
      GradientStop { position: 0.0; color: thumbMouse.pressed ? "#A9C2F8" : (thumbMouse.containsMouse ? "#DAE6FE" : "#C9D8FC") }
      GradientStop { position: 1.0; color: thumbMouse.pressed ? "#93AEF4" : (thumbMouse.containsMouse ? "#C1D4FD" : "#B4C8F6") }
    }
    // Grip: four short lines across the middle.
    Repeater {
      model: thumb.width > 12 && thumb.height > 12 ? 4 : 0
      delegate: Rectangle {
        required property int index
        color: index % 2 === 0 ? "#EEF4FE" : "#8CB0F8"
        x: bar.horizontal ? thumb.width / 2 - 4 + index * 2 : 4
        y: bar.horizontal ? 4 : thumb.height / 2 - 4 + index * 2
        width: bar.horizontal ? 1 : thumb.width - 8
        height: bar.horizontal ? thumb.height - 8 : 1
      }
    }
    MouseArea {
      id: thumbMouse
      anchors.fill: parent
      hoverEnabled: true
      property real pressAt: 0
      property real startPosition: 0
      onPressed: function(mouse) {
        var p = mapToItem(bar, mouse.x, mouse.y)
        pressAt = bar.horizontal ? p.x : p.y
        startPosition = bar.position
      }
      onPositionChanged: function(mouse) {
        if (!pressed) return
        var p = mapToItem(bar, mouse.x, mouse.y)
        var moved = (bar.horizontal ? p.x : p.y) - pressAt
        var room = bar.trackLength - bar.thumbLength
        if (room > 0) bar.scrollTo(startPosition + moved * bar.maxPosition / room)
      }
    }
  }
}
