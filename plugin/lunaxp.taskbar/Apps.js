.pragma library

// Start menu model helpers: program folders, the most-used list, and the
// ordering of the All Programs menu. Pure functions over plain data.

// Program folders, checked in this order: the first whose categories an app
// lists is where it goes. Apps in none of them sit at the top level, as
// programs did in the XP All Programs menu.
var FOLDERS = [
  { name: "Games", categories: ["Game"] },
  { name: "Development", categories: ["Development", "IDE", "Debugger", "RevisionControl"] },
  { name: "Internet", categories: ["WebBrowser", "Email", "Chat", "InstantMessaging", "IRCClient", "FileTransfer", "P2P", "News", "Network"] },
  { name: "Multimedia", categories: ["AudioVideo", "Audio", "Video", "Music", "Player", "Recorder", "TV"] },
  { name: "Graphics", categories: ["Graphics", "Photography", "2DGraphics", "3DGraphics", "RasterGraphics", "VectorGraphics", "Scanning"] },
  { name: "Office", categories: ["Office", "WordProcessor", "Spreadsheet", "Presentation", "Calendar", "ContactManagement", "Finance"] },
  { name: "System Tools", categories: ["System", "Settings", "Monitor", "PackageManager", "TerminalEmulator", "Security", "HardwareSettings", "DesktopSettings"] },
  { name: "Accessories", categories: ["Utility", "TextEditor", "Calculator", "Accessibility", "Archiving", "Compression", "FileManager", "Core"] }
]

// When nothing has been launched yet, the most-used list starts with one app
// of each of these kinds, where installed, then fills up alphabetically.
var SEED_GROUPS = [
  ["omarchy-terminal", "kitty", "Alacritty", "com.mitchellh.ghostty", "foot"],
  ["folio", "org.gnome.Nautilus", "thunar", "pcmanfm"],
  ["omarchy-launch-editor", "code", "nvim", "org.gnome.TextEditor"],
  ["spotify", "mpv", "vlc"],
  ["typora", "obsidian", "libreoffice-writer"],
  ["org.gnome.Calculator", "omacalc", "gimp", "org.pinta.Pinta", "localsend", "signal-desktop"]
]

function folderOf(categories) {
  var list = categories || []
  for (var f = 0; f < FOLDERS.length; f++) {
    var wanted = FOLDERS[f].categories
    for (var c = 0; c < list.length; c++) {
      if (wanted.indexOf(String(list[c])) !== -1) return FOLDERS[f].name
    }
  }
  return ""
}

function byName(a, b) {
  return String(a.name).toLowerCase().localeCompare(String(b.name).toLowerCase())
}

// entries: [{ id, name, categories, ... }]
// Returns { folders: [{ name, apps: [...] }], loose: [...] }, both sorted.
function programTree(entries) {
  var folders = {}
  var loose = []
  for (var i = 0; i < entries.length; i++) {
    var entry = entries[i]
    var folder = folderOf(entry.categories)
    if (folder === "") {
      loose.push(entry)
    } else {
      if (!folders[folder]) folders[folder] = []
      folders[folder].push(entry)
    }
  }
  var out = []
  for (var f = 0; f < FOLDERS.length; f++) {
    var name = FOLDERS[f].name
    if (folders[name] && folders[name].length > 0) out.push({ name: name, apps: folders[name].sort(byName) })
  }
  out.sort(byName)
  return { folders: out, loose: loose.sort(byName) }
}

// usage: { id: { count, last } }. Returns up to `limit` ids, most used first,
// skipping `exclude` and ids not in `available` (a set of installed ids).
function mostUsed(usage, available, exclude, limit) {
  var ids = []
  for (var id in usage) {
    if (!available[id] || exclude.indexOf(id) !== -1) continue
    ids.push(id)
  }
  ids.sort(function(a, b) {
    var ua = usage[a], ub = usage[b]
    if (ub.count !== ua.count) return ub.count - ua.count
    return (ub.last || 0) - (ua.last || 0)
  })
  ids = ids.slice(0, limit)

  for (var g = 0; g < SEED_GROUPS.length && ids.length < limit; g++) {
    var group = SEED_GROUPS[g]
    var taken = false
    for (var k = 0; k < group.length; k++) if (ids.indexOf(group[k]) !== -1) taken = true
    if (taken) continue
    for (var m = 0; m < group.length; m++) {
      var seed = group[m]
      if (available[seed] && exclude.indexOf(seed) === -1) { ids.push(seed); break }
    }
  }
  return ids
}

function recordLaunch(usage, id, now) {
  var next = {}
  for (var key in usage) next[key] = usage[key]
  var current = next[id] || { count: 0, last: 0 }
  next[id] = { count: current.count + 1, last: now }
  return next
}

// Recent files from a GTK recently-used.xbel document, newest first.
function recentFiles(xbel, limit) {
  var out = []
  var re = /<bookmark\s[^>]*>/g
  var match
  while ((match = re.exec(String(xbel || ""))) !== null) {
    var tag = match[0]
    var href = (/\bhref="([^"]+)"/.exec(tag) || [])[1] || ""
    if (href.indexOf("file://") !== 0) continue
    var when = (/\bvisited="([^"]+)"/.exec(tag) || /\bmodified="([^"]+)"/.exec(tag) || [])[1] || ""
    var stamp = Date.parse(when) || 0
    out.push({ url: decodeXml(href), stamp: stamp })
  }
  out.sort(function(a, b) { return b.stamp - a.stamp })
  var seen = {}
  var result = []
  for (var i = 0; i < out.length && result.length < limit; i++) {
    if (seen[out[i].url]) continue
    seen[out[i].url] = true
    result.push(out[i].url)
  }
  return result
}

function decodeXml(text) {
  return String(text).replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">")
    .replace(/&quot;/g, "\"").replace(/&apos;/g, "'")
}

function fileName(url) {
  var path = String(url).replace(/^file:\/\//, "")
  try { path = decodeURIComponent(path) } catch (e) {}
  var parts = path.split("/")
  return parts[parts.length - 1] || path
}

function localPath(url) {
  var path = String(url).replace(/^file:\/\//, "")
  try { return decodeURIComponent(path) } catch (e) { return path }
}

// A guess at a themed icon name for a file, from its extension.
function fileIcon(url) {
  var name = fileName(url).toLowerCase()
  var dot = name.lastIndexOf(".")
  var ext = dot >= 0 ? name.slice(dot + 1) : ""
  if (["png", "jpg", "jpeg", "gif", "webp", "bmp", "svg", "heic", "avif"].indexOf(ext) !== -1) return "image-x-generic"
  if (["mp3", "flac", "ogg", "wav", "m4a", "opus"].indexOf(ext) !== -1) return "audio-x-generic"
  if (["mp4", "mkv", "webm", "mov", "avi"].indexOf(ext) !== -1) return "video-x-generic"
  if (["pdf"].indexOf(ext) !== -1) return "application-pdf"
  if (["html", "htm"].indexOf(ext) !== -1) return "text-html"
  if (["zip", "tar", "gz", "xz", "zst", "7z", "rar"].indexOf(ext) !== -1) return "package-x-generic"
  if (["doc", "docx", "odt", "rtf"].indexOf(ext) !== -1) return "x-office-document"
  if (["xls", "xlsx", "ods", "csv"].indexOf(ext) !== -1) return "x-office-spreadsheet"
  return "text-x-generic"
}
