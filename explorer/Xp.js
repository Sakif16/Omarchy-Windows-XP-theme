.pragma library

// Luna measurements and colors for the Explorer window, at 96 dpi, matched
// against a reference screenshot of Windows XP's Explorer.

var font = "Tahoma"
var fontSize = 11            // Tahoma 8 pt
var fontSizeHeader = 12      // task pane group titles

// Menu bar, toolbar and address bar ("rebar" bands).
var bandFace = "#F1F1EB"
var bandToolTop = "#F2F1EB"
var bandToolBottom = "#EFEEE3"
var bandRuleDark = "#D8D2BD"
var bandRuleLight = "#FFFFFF"
var addressTop = "#EEEEE9"
var addressBottom = "#ECEDE6"
var addressShadow = ["#ECEBE3", "#E9E8DD", "#E0DFD1", "#CDCABB"]
var addressLabel = "#7F7C73"
var fieldBorder = "#7F9DB9"

// Toolbar buttons.
var buttonHoverBorder = "#CECEC3"
var buttonHoverTop = "#FFFFFF"
var buttonHoverBottom = "#EBEADB"
var buttonDownBorder = "#9D9D92"
var buttonDownTop = "#E3E2DA"
var buttonDownBottom = "#EDECE4"
var toolSeparatorDark = "#C5C2B2"
var toolSeparatorLight = "#FFFFFF"

// Task pane.
var paneTop = "#7AA1E6"
var paneBottom = "#6375D6"
var paneEdge = "#7394E1"
var groupHeaderLeft = "#FFFFFF"
var groupHeaderRight = "#C6D3F7"
var groupBody = "#D6DFF7"
var groupBorder = "#FFFFFF"
var groupTitle = "#215DC6"
var groupTitleHover = "#428EFF"
var link = "#215DC6"
var linkHover = "#428EFF"

// Content area.
var contentBackground = "#FFFFFF"
var sectionRule = "#4699FF"
var textGray = "#808080"
var selection = "#316AC5"
var selectionText = "#FFFFFF"
var selectionInactive = "#ECE9D8"

// Menus and dialogs.
var menuBorder = "#ACA899"
var menuBackground = "#FFFFFF"
var menuDisabled = "#ACA899"
var face = "#ECE9D8"
var dialogFrame = "#0831D9"

// Details view column header.
var headerTop = "#FFFFFF"
var headerBottom = "#EBEADB"
var headerRule = "#D6D2C2"

// ----------------------------------------------------------------- paths

var COMPUTER = "computer:///"
var TRASH = "trash:///"
var SEARCH = "search:///"

function isVirtual(location) {
  return location === COMPUTER || location === TRASH || location === SEARCH
}

function fileName(path) {
  var p = String(path)
  if (p === "/") return "/"
  while (p.length > 1 && p.charAt(p.length - 1) === "/") p = p.slice(0, -1)
  var i = p.lastIndexOf("/")
  return i === -1 ? p : p.slice(i + 1)
}

function parentOf(path) {
  var p = String(path)
  while (p.length > 1 && p.charAt(p.length - 1) === "/") p = p.slice(0, -1)
  if (p === "/" || p === "") return ""
  var i = p.lastIndexOf("/")
  return i <= 0 ? "/" : p.slice(0, i)
}

function joinPath(dir, name) {
  return dir === "/" ? "/" + name : dir + "/" + name
}

function suffixOf(name) {
  var n = String(name)
  var i = n.lastIndexOf(".")
  return i <= 0 ? "" : n.slice(i + 1).toLowerCase()
}

function baseNameOf(name) {
  var n = String(name)
  var i = n.lastIndexOf(".")
  return i <= 0 ? n : n.slice(0, i)
}

// --------------------------------------------------------------- numbers

function pad2(n) { return n < 10 ? "0" + n : String(n) }

// "12/19/2026 3:49 AM", as XP's English (United States) settings show dates.
function toDate(value) {
  if (value === undefined || value === null || value === "") return null
  var d = (typeof value === "number") ? new Date(value) : value
  return d && typeof d.getTime === "function" && !isNaN(d.getTime()) ? d : null
}

function formatDate(value) {
  var date = toDate(value)
  if (!date) return ""
  var h = date.getHours()
  var ap = h < 12 ? "AM" : "PM"
  h = h % 12
  if (h === 0) h = 12
  return (date.getMonth() + 1) + "/" + date.getDate() + "/" + date.getFullYear() + " " +
    h + ":" + pad2(date.getMinutes()) + " " + ap
}

var DAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August",
              "September", "October", "November", "December"]

// "Friday, December 19, 2026, 3:49 AM", as the Details pane and Properties show it.
function formatLong(value) {
  var date = toDate(value)
  if (!date) return ""
  var h = date.getHours()
  var ap = h < 12 ? "AM" : "PM"
  h = h % 12
  if (h === 0) h = 12
  return DAYS[date.getDay()] + ", " + MONTHS[date.getMonth()] + " " + date.getDate() + ", " + date.getFullYear() +
    ", " + h + ":" + pad2(date.getMinutes()) + " " + ap
}

function groupDigits(n) {
  return String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
}

// Details view: always whole kilobytes, rounded up ("1 KB" for 1 byte).
function sizeKB(bytes) {
  if (bytes === undefined || bytes === null || bytes < 0) return ""
  if (bytes === 0) return "0 KB"
  return groupDigits(Math.ceil(bytes / 1024)) + " KB"
}

// Tiles, status bar and Properties: three significant digits, as XP shows them.
function sizeShort(bytes) {
  if (bytes === undefined || bytes === null || bytes < 0) return ""
  if (bytes < 1024) return bytes + " bytes"
  var units = ["KB", "MB", "GB", "TB"]
  var value = bytes / 1024
  var u = 0
  while (value >= 1000 && u < units.length - 1) { value /= 1024; u++ }
  var digits = value >= 100 ? 0 : value >= 10 ? 1 : 2
  var text = value.toFixed(digits)
  if (text.indexOf(".") !== -1) text = text.replace(/0+$/, "").replace(/\.$/, "")
  return text + " " + units[u]
}

function sizeLong(bytes) {
  if (bytes === undefined || bytes === null || bytes < 0) return ""
  if (bytes < 1024) return groupDigits(bytes) + " bytes"
  return sizeShort(bytes) + " (" + groupDigits(bytes) + " bytes)"
}

// ------------------------------------------------------------------ types

var TYPES = {
  txt: "Text Document", log: "Text Document", md: "Markdown Document", nfo: "System Information File",
  jpg: "JPEG Image", jpeg: "JPEG Image", png: "PNG Image", gif: "GIF Image", bmp: "Bitmap Image",
  webp: "WebP Image", svg: "SVG Document", ico: "Icon", tif: "TIFF Image", tiff: "TIFF Image",
  heic: "HEIC Image", avif: "AVIF Image", psd: "Photoshop Image", xcf: "GIMP Image",
  mp3: "MP3 Format Sound", wav: "Wave Sound", ogg: "Ogg Audio", flac: "FLAC Audio", m4a: "MPEG-4 Audio",
  opus: "Opus Audio", aac: "AAC Audio", mid: "MIDI Sequence", midi: "MIDI Sequence",
  mp4: "MPEG-4 Video", mkv: "Matroska Video", avi: "Video Clip", webm: "WebM Video", mov: "QuickTime Movie",
  wmv: "Windows Media Video", mpg: "Movie Clip", mpeg: "Movie Clip",
  zip: "Compressed (zipped) Folder", tar: "TAR Archive", gz: "GZip Archive", tgz: "GZip Archive",
  bz2: "BZip2 Archive", xz: "XZ Archive", zst: "Zstandard Archive", "7z": "7-Zip Archive", rar: "RAR Archive",
  iso: "Disc Image File", img: "Disk Image File", deb: "Debian Package", rpm: "RPM Package",
  pdf: "PDF Document", doc: "Word Document", docx: "Word Document", odt: "OpenDocument Text",
  rtf: "Rich Text Format", xls: "Excel Worksheet", xlsx: "Excel Worksheet", ods: "OpenDocument Spreadsheet",
  csv: "CSV File", ppt: "PowerPoint Presentation", pptx: "PowerPoint Presentation",
  odp: "OpenDocument Presentation", odg: "OpenDocument Drawing",
  htm: "HTML Document", html: "HTML Document", xml: "XML Document", json: "JSON File", yaml: "YAML File",
  yml: "YAML File", toml: "TOML File", ini: "Configuration Settings", conf: "Configuration Settings",
  cfg: "Configuration Settings", css: "Cascading Style Sheet",
  sh: "Shell Script", bash: "Shell Script", py: "Python File", js: "JScript Script File", ts: "TypeScript File",
  c: "C Source File", h: "C Header File", cpp: "C++ Source File", hpp: "C++ Header File", rs: "Rust Source File",
  go: "Go Source File", java: "Java Source File", rb: "Ruby File", lua: "Lua File", qml: "QML File",
  exe: "Application", msi: "Windows Installer Package", bat: "MS-DOS Batch File", appimage: "Application",
  desktop: "Shortcut", lnk: "Shortcut", url: "Internet Shortcut",
  ttf: "TrueType Font file", otf: "OpenType Font File", woff: "Web Font", woff2: "Web Font",
  crt: "Security Certificate", pem: "Security Certificate", cer: "Security Certificate", key: "Private Key",
  torrent: "Torrent File", ics: "iCalendar File", vcf: "vCard File", eml: "E-mail Message",
  db: "Database File", sqlite: "Database File", sql: "SQL File", bak: "Backup File", tmp: "Temporary File"
}

function typeName(name, isDir) {
  if (isDir) return "File Folder"
  var suffix = suffixOf(name)
  if (suffix === "") return "File"
  return TYPES[suffix] || (suffix.toUpperCase() + " File")
}

var IMAGE_SUFFIXES = ["jpg", "jpeg", "png", "gif", "bmp", "webp", "svg", "ico", "tif", "tiff", "avif"]

function isImage(name) {
  return IMAGE_SUFFIXES.indexOf(suffixOf(name)) !== -1
}

// Tango icon (assets/tango/<name>.svg) for a file name.
function fileIcon(name) {
  var s = suffixOf(name)
  if (isImage(name) || ["psd", "xcf", "heic"].indexOf(s) !== -1) return "image-x-generic"
  if (["mp3", "wav", "ogg", "flac", "m4a", "opus", "aac", "mid", "midi", "wma"].indexOf(s) !== -1) return "audio-x-generic"
  if (["mp4", "mkv", "avi", "webm", "mov", "wmv", "mpg", "mpeg", "m4v"].indexOf(s) !== -1) return "video-x-generic"
  if (["zip", "tar", "gz", "tgz", "bz2", "xz", "zst", "7z", "rar", "iso", "img", "deb", "rpm", "pkg"].indexOf(s) !== -1) return "package-x-generic"
  if (["doc", "docx", "odt", "rtf", "pdf"].indexOf(s) !== -1) return "x-office-document"
  if (["xls", "xlsx", "ods", "csv"].indexOf(s) !== -1) return "x-office-spreadsheet"
  if (["ppt", "pptx", "odp"].indexOf(s) !== -1) return "x-office-presentation"
  if (["odg", "svg"].indexOf(s) !== -1) return "x-office-drawing"
  if (["htm", "html", "url", "xml"].indexOf(s) !== -1) return "text-html"
  if (["sh", "bash", "py", "js", "ts", "rb", "lua", "pl", "bat", "qml"].indexOf(s) !== -1) return "text-x-script"
  if (["exe", "msi", "appimage", "bin", "run", "desktop"].indexOf(s) !== -1) return "application-x-executable"
  if (["ttf", "otf", "woff", "woff2"].indexOf(s) !== -1) return "font-x-generic"
  if (["crt", "pem", "cer", "key"].indexOf(s) !== -1) return "application-certificate"
  if (["ics"].indexOf(s) !== -1) return "x-office-calendar"
  if (["vcf"].indexOf(s) !== -1) return "x-office-address-book"
  return "text-x-generic"
}

// Dialog caption (title bar), top to bottom.
var captionStops = [
  [0.00, "#0058EE"], [0.04, "#3593FF"], [0.06, "#288EFF"], [0.08, "#127DFF"],
  [0.10, "#036FFC"], [0.14, "#0262EE"], [0.20, "#0057E5"], [0.24, "#0054E3"],
  [0.56, "#0055EB"], [0.66, "#005BF5"], [0.76, "#026AFE"], [0.86, "#0062EF"],
  [0.92, "#0052D6"], [0.94, "#0040AB"], [1.00, "#003092"]
]
var fontTitle = "Trebuchet MS"
var fontSizeTitle = 13
