import QtQuick
import Quickshell

// An application or file icon from a list of candidates: icon-theme names,
// absolute paths, or URLs. The first that resolves is drawn; a missing one
// falls back to the generic program icon.
Image {
  id: icon

  property var names: []
  property int size: 16
  property string fallbackName: "application-x-executable"

  readonly property string fallback: Qt.resolvedUrl("assets/tango/" + fallbackName + ".svg")

  width: size
  height: size
  sourceSize.width: size * 2
  sourceSize.height: size * 2
  fillMode: Image.PreserveAspectFit
  smooth: true
  mipmap: true
  asynchronous: true
  cache: true
  source: resolve(names)

  function resolve(list) {
    var candidates = Array.isArray(list) ? list : [list]
    for (var i = 0; i < candidates.length; i++) {
      var value = String(candidates[i] || "")
      if (value.length === 0) continue
      if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0 || value.indexOf("qrc:") === 0) return value
      if (value.charAt(0) === "/") return "file://" + value
      var themed = Quickshell.iconPath(value, true)
      if (themed && themed.length > 0) return themed
    }
    return fallback
  }

  onStatusChanged: {
    if (status === Image.Error && String(source) !== fallback) source = fallback
  }
}
