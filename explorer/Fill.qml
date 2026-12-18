import QtQuick

// A rectangle painted with one of the Luna gradients from Luna.js, given as
// [[position, color], ...]. Vertical unless horizontal is set.
Rectangle {
  id: fill

  property var stopList: []
  property bool horizontal: false

  gradient: Gradient {
    id: grad
    orientation: fill.horizontal ? Gradient.Horizontal : Gradient.Vertical
  }

  Component {
    id: stopComponent
    GradientStop {}
  }

  function rebuild() {
    var list = []
    var source = fill.stopList || []
    for (var i = 0; i < source.length; i++)
      list.push(stopComponent.createObject(grad, { position: source[i][0], color: source[i][1] }))
    grad.stops = list
  }

  onStopListChanged: rebuild()
  Component.onCompleted: rebuild()
}
