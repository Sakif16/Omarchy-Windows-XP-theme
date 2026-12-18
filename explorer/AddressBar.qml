import QtQuick
import "Xp.js" as Xp

// The address band: a gray "Address" label, a white field with the folder's
// icon, its drop-down button, and the green Go button.
Item {
  id: bar

  property string address: ""
  property url icon
  signal submitted(string text)
  signal dropdownRequested(real x, real y, real width)

  height: 22

  function focusField() {
    field.forceActiveFocus()
    field.selectAll()
  }

  // Band face, darkening toward the bottom.
  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0.0; color: Xp.addressTop }
      GradientStop { position: 0.75; color: Xp.addressBottom }
      GradientStop { position: 0.82; color: Xp.addressShadow[0] }
      GradientStop { position: 0.88; color: Xp.addressShadow[1] }
      GradientStop { position: 0.94; color: Xp.addressShadow[2] }
      GradientStop { position: 1.0; color: Xp.addressShadow[3] }
    }
  }

  XpText {
    id: label
    x: 7
    anchors.verticalCenter: parent.verticalCenter
    text: "Address"
    color: Xp.addressLabel
    elide: Text.ElideNone
  }

  Rectangle {
    id: box
    x: label.x + label.implicitWidth + 4
    width: go.x - 5 - x
    height: parent.height
    color: "#FFFFFF"
    border.color: Xp.fieldBorder

    Image {
      id: boxIcon
      x: 4
      anchors.verticalCenter: parent.verticalCenter
      width: 16
      height: 16
      sourceSize.width: 32
      sourceSize.height: 32
      smooth: true
      mipmap: true
      source: bar.icon
    }

    TextInput {
      id: field
      x: boxIcon.x + 16 + 4
      width: combo.x - 2 - x
      anchors.verticalCenter: parent.verticalCenter
      font.family: Xp.font
      font.pixelSize: Xp.fontSize
      renderType: Text.NativeRendering
      color: "#000000"
      selectionColor: Xp.selection
      selectedTextColor: Xp.selectionText
      selectByMouse: true
      clip: true
      text: bar.address
      onAccepted: bar.submitted(field.text)
      Keys.onEscapePressed: { field.text = bar.address; field.focus = false }
      onActiveFocusChanged: if (activeFocus) Qt.callLater(field.selectAll)
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_F4) { bar.dropdownRequested(box.x, bar.height, box.width); event.accepted = true }
      }
    }
    // Keep showing the folder while the field isn't being edited.
    Connections {
      target: bar
      function onAddressChanged() { if (!field.activeFocus) field.text = bar.address }
    }

    Image {
      id: combo
      anchors.right: parent.right
      anchors.rightMargin: 1
      anchors.verticalCenter: parent.verticalCenter
      source: "assets/combo.svg"
      sourceSize.width: 17
      sourceSize.height: 20
      opacity: comboMouse.pressed ? 0.8 : 1
      MouseArea {
        id: comboMouse
        anchors.fill: parent
        onClicked: bar.dropdownRequested(box.x, bar.height, box.width)
      }
    }
  }

  // Go: a green arrow and its label, raised under the pointer.
  Item {
    id: go
    anchors.right: parent.right
    anchors.rightMargin: 3
    width: 20 + 4 + goText.implicitWidth + 8
    height: parent.height
    Rectangle {
      anchors.fill: parent
      radius: 3
      visible: goMouse.containsMouse
      border.color: goMouse.pressed ? Xp.buttonDownBorder : Xp.buttonHoverBorder
      gradient: Gradient {
        GradientStop { position: 0.0; color: goMouse.pressed ? Xp.buttonDownTop : Xp.buttonHoverTop }
        GradientStop { position: 1.0; color: goMouse.pressed ? Xp.buttonDownBottom : Xp.buttonHoverBottom }
      }
    }
    Image {
      id: goIcon
      x: 3
      anchors.verticalCenter: parent.verticalCenter
      source: "assets/go.svg"
      sourceSize.width: 20
      sourceSize.height: 20
      width: 18
      height: 18
    }
    XpText {
      id: goText
      x: goIcon.x + 18 + 5
      anchors.verticalCenter: parent.verticalCenter
      text: "Go"
      elide: Text.ElideNone
    }
    MouseArea {
      id: goMouse
      anchors.fill: parent
      hoverEnabled: true
      onClicked: bar.submitted(field.text)
    }
  }
}
