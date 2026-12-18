.pragma library

// Measurements and colors of the Luna (blue) visual style at 96 dpi.

var taskbarHeight = 30
var fontUi = "Tahoma"
var fontTitle = "Trebuchet MS"
var fontSize = 11          // Tahoma 8 pt
var fontSizeTitle = 13     // Trebuchet MS 10 pt

// Taskbar body, top to bottom.
var taskbarStops = [
  [0.00, "#1F2F86"], [0.03, "#3165C4"], [0.06, "#3682E5"], [0.10, "#4490E6"],
  [0.12, "#3883E5"], [0.15, "#2B71E0"], [0.18, "#2663DA"], [0.20, "#235BD6"],
  [0.23, "#2258D5"], [0.38, "#2157D6"], [0.54, "#245DDB"], [0.86, "#2562DF"],
  [0.89, "#245FDC"], [0.92, "#2158D4"], [0.95, "#1D4EC0"], [1.00, "#1941A5"]
]

// Notification area ("tray") body.
var trayStops = [
  [0.00, "#0C59B9"], [0.06, "#139EE9"], [0.10, "#18B5F2"], [0.14, "#139BEB"],
  [0.19, "#1290E8"], [0.63, "#0D8DEA"], [0.81, "#0D9FF1"], [0.88, "#0F9EED"],
  [0.91, "#119BE9"], [0.94, "#1392E2"], [0.97, "#137ED7"], [1.00, "#095BC9"]
]

// Start button.
var startStops = [
  [0.00, "#3C8F3C"], [0.06, "#7CC678"], [0.14, "#5DB357"], [0.45, "#3EA03A"],
  [0.70, "#349A30"], [0.90, "#2C872A"], [1.00, "#1F6B1D"]
]
var startHoverStops = [
  [0.00, "#4FA24F"], [0.06, "#92D58D"], [0.14, "#71C26A"], [0.45, "#4FB34A"],
  [0.70, "#43AA3F"], [0.90, "#379735"], [1.00, "#287A26"]
]
var startPressedStops = [
  [0.00, "#215F21"], [0.10, "#2E7F2C"], [0.50, "#2F862C"], [0.90, "#307F2D"],
  [1.00, "#2A702A"]
]

// Task buttons.
var taskIdle = "#3C81F3"
var taskHover = "#53A3FF"
var taskActive = "#1E52B7"
var taskActiveHover = "#1C4CAA"

// Start menu.
var menuHeaderStops = [
  [0.00, "#1868CE"], [0.12, "#0E60CB"], [0.20, "#0E60CB"], [0.32, "#1164CF"],
  [0.33, "#1667CF"], [0.47, "#1B6CD3"], [0.54, "#1E70D9"], [0.60, "#2476DC"],
  [0.65, "#297AE0"], [0.77, "#3482E3"], [0.79, "#3786E5"], [0.90, "#428EE9"],
  [1.00, "#4791EB"]
]
var menuFooterStops = [
  [0.00, "#4282D6"], [0.03, "#3B85E0"], [0.05, "#418AE3"], [0.17, "#418AE3"],
  [0.21, "#3C87E2"], [0.26, "#3786E4"], [0.29, "#3482E3"], [0.39, "#2E7EE1"],
  [0.49, "#2374DF"], [0.57, "#2072DB"], [0.62, "#1969DB"], [0.72, "#1765D8"],
  [0.75, "#1361D5"], [0.83, "#105BD2"], [0.88, "#0A59CF"], [1.00, "#0A4FC0"]
]
var menuFrame = "#0D52C5"
var menuRight = "#D3E5FA"
var menuRightBorder = "#95BDEE"
var menuRightText = "#00136B"
var menuHighlight = "#316AC5"
var menuSeparator = "#C5C2B2"
var menuRightSeparator = "#A5C0EB"
var menuOrange = "#DA884A"

// Classic surfaces.
var face = "#ECE9D8"
var faceDark = "#ACA899"
var tooltip = "#FFFFE1"
var buttonBorder = "#003C74"
var hotTrack = "#E5A01A"

// Window caption (dialog frames drawn in QML).
var captionStops = [
  [0.00, "#0058EE"], [0.04, "#3593FF"], [0.06, "#288EFF"], [0.08, "#127DFF"],
  [0.10, "#036FFC"], [0.14, "#0262EE"], [0.20, "#0057E5"], [0.24, "#0054E3"],
  [0.56, "#0055EB"], [0.66, "#005BF5"], [0.76, "#026AFE"], [0.86, "#0062EF"],
  [0.92, "#0052D6"], [0.94, "#0040AB"], [1.00, "#003092"]
]
var windowFrame = "#0831D9"

function stops(list) {
  return list
}
