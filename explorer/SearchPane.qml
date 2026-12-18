import QtQuick
import "Xp.js" as Xp

// The Search Companion: file name and a word or phrase to look for, under
// the folder that was open. Results show in the window as "Search Results".
Item {
  id: pane

  property var explorer
  signal closeRequested()

  PaneHeader {
    id: header
    width: parent.width
    title: "Search Companion"
    onCloseRequested: pane.closeRequested()
  }

  Rectangle {
    anchors.fill: parent
    anchors.topMargin: header.height
    gradient: Gradient {
      GradientStop { position: 0.0; color: Xp.paneTop }
      GradientStop { position: 1.0; color: Xp.paneBottom }
    }

    Rectangle {
      id: card
      x: 10
      y: 12
      width: parent.width - 20
      height: form.height + 22
      radius: 3
      color: "#FFFFFF"
      border.color: "#C6D3F7"

      Column {
        id: form
        x: 10
        y: 10
        width: parent.width - 20
        spacing: 4

        XpText {
          textFormat: Text.PlainText
          width: parent.width
          text: "Search by any or all of the criteria below."
          wrapMode: Text.Wrap
          font.family: Xp.font
          font.pixelSize: Xp.fontSize
          font.bold: true
          renderType: Text.NativeRendering
          color: Xp.groupTitle
        }
        Item { width: 1; height: 6 }
        XpText { text: "All or part of the file name:"; elide: Text.ElideNone }
        XpField {
          id: nameField
          width: parent.width
          text: pane.explorer.searchName
          onAccepted: pane.start()
        }
        Item { width: 1; height: 4 }
        XpText { text: "A word or phrase in the file:"; elide: Text.ElideNone }
        XpField {
          id: phraseField
          width: parent.width
          text: pane.explorer.searchPhrase
          onAccepted: pane.start()
        }
        Item { width: 1; height: 4 }
        XpText { text: "Look in:"; elide: Text.ElideNone }
        Rectangle {
          width: parent.width
          height: 21
          color: "#FFFFFF"
          border.color: Xp.fieldBorder
          Image {
            x: 3
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            sourceSize.width: 32
            sourceSize.height: 32
            source: pane.explorer.app.folderIcon(pane.explorer.searchRoot)
          }
          XpText {
            x: 23
            width: parent.width - 26
            height: parent.height
            text: pane.explorer.app.displayName(pane.explorer.searchRoot)
          }
        }
        Item { width: 1; height: 8 }
        Row {
          anchors.right: parent.right
          spacing: 6
          XpButton {
            text: "Back"
            onClicked: pane.closeRequested()
          }
          XpButton {
            text: pane.explorer.searching ? "Stop" : "Search"
            isDefault: true
            onClicked: pane.explorer.searching ? pane.explorer.stopSearch() : pane.start()
          }
        }
        Item { width: 1; height: 4 }
        Text {
          textFormat: Text.PlainText
          width: parent.width
          visible: text !== ""
          text: pane.explorer.searchStatus
          wrapMode: Text.Wrap
          font.family: Xp.font
          font.pixelSize: Xp.fontSize
          renderType: Text.NativeRendering
        }
      }
    }
  }

  function start() {
    pane.explorer.startSearch(nameField.text, phraseField.text)
  }
  function focusName() { nameField.focusField() }
}
