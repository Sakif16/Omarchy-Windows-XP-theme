//@ pragma AppId lunaxp-explorer
// Luna XP Explorer: an XP-style file manager for Omarchy.
//
// One process serves every Explorer window. Start or reach it with
// omarchy-luna-xp-explorer [folder|file|computer:///|trash:///]; that script
// asks a running instance over IPC (target "explorer") and starts one if
// there is none, passing the first folder in LUNAXP_EXPLORER_OPEN.
import QtQuick
import QtQml
import Quickshell
import Quickshell.Io
import "Xp.js" as Xp

ShellRoot {
  id: explorerApp

  readonly property string home: Quickshell.env("HOME") || "/"
  readonly property string user: Quickshell.env("USER") || "User"
  readonly property string userTitle: user.charAt(0).toUpperCase() + user.slice(1)
  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || home + "/.local/state") + "/lunaxp"
  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || home + "/.config"
  readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || home + "/.local/share"
  readonly property string trashFiles: dataHome + "/Trash/files"
  readonly property string assets: Qt.resolvedUrl("assets/")

  function asset(name) { return explorerApp.assets + name }
  function tango(name) { return explorerApp.assets + "tango/" + name + ".svg" }

  // ------------------------------------------------------------- windows
  ListModel { id: windowModel }
  property int nextWindowId: 1

  function openWindow(path, select) {
    windowModel.append({ windowId: explorerApp.nextWindowId++, startPath: explorerApp.normalize(path), startSelect: String(select || "") })
  }
  function windowClosed(windowId) {
    for (var i = 0; i < windowModel.count; i++) {
      if (windowModel.get(i).windowId === windowId) { windowModel.remove(i); break }
    }
    if (windowModel.count === 0) quitTimer.restart()
  }
  // A window closing and another opening at once (a launch racing a close)
  // must not end the process: quit only if still empty a moment later.
  Timer { id: quitTimer; interval: 1500; onTriggered: if (windowModel.count === 0) Qt.quit() }

  Instantiator {
    model: windowModel
    delegate: ExplorerWindow {
      required property int windowId
      required property string startPath
      required property string startSelect
      app: explorerApp
      initialPath: startPath
      initialSelect: startSelect
      onWindowFinished: explorerApp.windowClosed(windowId)
    }
  }

  Component.onCompleted: {
    explorerApp.run(["mkdir", "-p", explorerApp.stateDir])
    explorerApp.refreshTrash()
    explorerApp.openWindow(Quickshell.env("LUNAXP_EXPLORER_OPEN") || "", Quickshell.env("LUNAXP_EXPLORER_SELECT") || "")
  }

  IpcHandler {
    target: "explorer"
    function open(path: string, select: string): string {
      explorerApp.openWindow(path, select)
      return "ok"
    }
  }

  // Turns what a caller passes (a path, ~, a file:// URL) into a location.
  function normalize(path) {
    var p = String(path || "").trim()
    if (p === "") return explorerApp.dirs.documents || explorerApp.home
    if (p === "computer:" || p === "computer:/" || p === "computer://" || p === Xp.COMPUTER) return Xp.COMPUTER
    if (p === "trash:" || p === "trash:/" || p === "trash://" || p === Xp.TRASH) return Xp.TRASH
    if (p.indexOf("file://") === 0) {
      p = p.slice(7)
      try { p = decodeURIComponent(p) } catch (e) {}
    }
    if (p === "~") p = explorerApp.home
    else if (p.indexOf("~/") === 0) p = explorerApp.home + p.slice(1)
    if (p.charAt(0) !== "/") p = explorerApp.home + "/" + p
    while (p.length > 1 && p.charAt(p.length - 1) === "/") p = p.slice(0, -1)
    return p
  }

  // ------------------------------------------------------------- helpers
  Component { id: runnerComponent; Runner {} }

  // Runs argv and calls callback(exitCode, stdout, stderr) when done.
  function run(argv, callback) {
    var runner = runnerComponent.createObject(explorerApp, { command: argv, callback: callback || null })
    runner.running = true
    return runner
  }
  function detach(argv, workingDirectory) {
    if (workingDirectory) Quickshell.execDetached({ command: argv, workingDirectory: workingDirectory })
    else Quickshell.execDetached(argv)
  }

  // --------------------------------------------------- XDG user folders
  // From ~/.config/user-dirs.dirs, so "My Documents" follows a renamed folder.
  property var dirs: ({
    desktop: home + "/Desktop", documents: home + "/Documents", pictures: home + "/Pictures",
    music: home + "/Music", videos: home + "/Videos", publicShare: home + "/Public", download: home + "/Downloads"
  })
  FileView {
    path: explorerApp.configHome + "/user-dirs.dirs"
    printErrors: false
    onLoaded: {
      var found = Object.assign({}, explorerApp.dirs)
      var keys = { DESKTOP: "desktop", DOCUMENTS: "documents", PICTURES: "pictures", MUSIC: "music",
                   VIDEOS: "videos", PUBLICSHARE: "publicShare", DOWNLOAD: "download" }
      var lines = text().split("\n")
      for (var i = 0; i < lines.length; i++) {
        var m = lines[i].match(/^\s*XDG_([A-Z]+)_DIR\s*=\s*"(.*)"\s*$/)
        if (!m || !keys[m[1]]) continue
        var value = m[2].replace(/^\$HOME/, explorerApp.home)
        if (value.length > 1) value = value.replace(/\/+$/, "")
        if (value.charAt(0) !== "/") continue
        // Set to the home folder means turned off (xdg-user-dirs): the
        // desktop is then home itself, and the others don't exist.
        if (value === explorerApp.home && m[1] !== "DESKTOP") value = ""
        found[keys[m[1]]] = value
      }
      explorerApp.dirs = found
    }
  }

  // Names and icons XP gives its special folders.
  function specialName(path) {
    if (path === Xp.COMPUTER) return "My Computer"
    if (path === Xp.TRASH) return "Recycle Bin"
    if (path === Xp.SEARCH) return "Search Results"
    if (path === explorerApp.dirs.documents) return "My Documents"
    if (path === explorerApp.dirs.pictures) return "My Pictures"
    if (path === explorerApp.dirs.music) return "My Music"
    if (path === explorerApp.dirs.videos) return "My Videos"
    // With no Desktop folder of its own (XDG_DESKTOP_DIR=$HOME), the home
    // folder keeps the user's name.
    if (path === explorerApp.dirs.desktop && path !== explorerApp.home) return "Desktop"
    if (path === explorerApp.dirs.publicShare) return "Shared Documents"
    return ""
  }
  function displayName(path) {
    var special = explorerApp.specialName(path)
    if (special !== "") return special
    if (path === "/") return explorerApp.driveNameFor("/") || "Local Disk (/)"
    var drive = explorerApp.driveAt(path)
    if (drive) return drive.name
    if (path === explorerApp.home) return explorerApp.userTitle
    return Xp.fileName(path)
  }
  // Address bar: special folders by name, everything else as its full path.
  function addressText(path) {
    var special = explorerApp.specialName(path)
    return special !== "" ? special : path
  }
  function folderIcon(path) {
    if (path === Xp.COMPUTER) return explorerApp.tango("computer")
    if (path === Xp.TRASH) return explorerApp.tango(explorerApp.trashCount > 0 ? "user-trash-full" : "user-trash")
    if (path === Xp.SEARCH) return explorerApp.tango("folder-saved-search")
    if (path === explorerApp.dirs.documents) return explorerApp.asset("my-documents.png")
    if (path === explorerApp.dirs.pictures) return explorerApp.asset("my-pictures.png")
    if (path === explorerApp.dirs.music) return explorerApp.asset("my-music.png")
    if (path === explorerApp.dirs.videos) return explorerApp.asset("my-videos.png")
    if (path === explorerApp.dirs.desktop && path !== explorerApp.home) return explorerApp.tango("user-desktop")
    var drive = explorerApp.driveAt(path)
    if (drive) return explorerApp.tango(drive.icon)
    return explorerApp.asset("folder.png")
  }

  // -------------------------------------------------------------- settings
  property var settings: ({ view: "tiles", showHidden: false, statusBar: false, hideExtensions: false })
  function setSetting(key, value) {
    var next = Object.assign({}, explorerApp.settings)
    next[key] = value
    explorerApp.settings = next
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
  }
  FileView {
    id: settingsFile
    path: explorerApp.stateDir + "/explorer.json"
    printErrors: false
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        if (parsed && typeof parsed === "object") explorerApp.settings = Object.assign({}, explorerApp.settings, parsed)
      } catch (e) {}
    }
  }

  // ------------------------------------------------------------- clipboard
  // Shared by every window; also offered to other apps as a URI list.
  property var clipboard: ({ paths: [], cut: false })
  function setClipboard(paths, cut) {
    explorerApp.clipboard = { paths: paths.slice(), cut: !!cut }
    var uris = paths.map(function(p) { return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F") }).join("\r\n")
    explorerApp.run(["wl-copy", "--type", "text/uri-list", "--", uris])
  }
  function clearClipboard() { explorerApp.clipboard = { paths: [], cut: false } }

  // ----------------------------------------------------------------- drives
  // [{ name, device, label, fstype, size, free, mount, mounts, removable, icon, kind }]
  property var drives: []
  function driveAt(path) {
    for (var i = 0; i < explorerApp.drives.length; i++) {
      if (explorerApp.drives[i].mount !== "" && explorerApp.drives[i].mount === path) return explorerApp.drives[i]
    }
    return null
  }
  function driveNameFor(path) {
    var d = explorerApp.driveAt(path)
    return d ? d.name : ""
  }
  function refreshDrives() {
    if (drivesProbe.running) return
    drivesProbe.running = true
  }
  Process {
    id: drivesProbe
    command: ["lsblk", "-J", "-b", "-o", "NAME,PATH,LABEL,FSTYPE,FSSIZE,FSAVAIL,SIZE,MOUNTPOINTS,RM,HOTPLUG,TYPE"]
    stdout: StdioCollector {
      onStreamFinished: {
        try { explorerApp.drives = explorerApp.parseDrives(JSON.parse(text)) } catch (e) { console.warn("lunaxp-explorer: lsblk:", e) }
      }
    }
  }
  Component.onDestruction: drivesProbe.running = false

  function parseDrives(json) {
    var out = []
    var seen = {}
    function visit(node, removable) {
      var isRemovable = removable || node.rm === true || node.hotplug === true
      var mounts = (node.mountpoints || []).filter(function(m) { return m && m !== "[SWAP]" })
      var fs = node.fstype || ""
      var usable = fs !== "" && fs !== "swap" && fs !== "crypto_LUKS" && fs.indexOf("_member") === -1 && fs !== "LVM2_member"
      var system = mounts.some(function(m) { return m === "/boot" || m.indexOf("/boot/") === 0 || m === "/efi" })
      var optical = node.type === "rom"
      if ((usable || optical) && !system && !seen[node.path]) {
        seen[node.path] = true
        var mount = mounts.indexOf("/") !== -1 ? "/" : (mounts.slice().sort(function(a, b) { return a.length - b.length })[0] || "")
        var where = mount !== "" ? mount : (node.name || "")
        var base = optical ? "CD Drive" : (node.label ? node.label : (isRemovable ? "Removable Disk" : "Local Disk"))
        out.push({
          name: base + " (" + where + ")",
          device: node.path || "",
          label: node.label || "",
          fstype: fs,
          size: Number(node.fssize || node.size || 0),
          free: node.fsavail === null || node.fsavail === undefined ? -1 : Number(node.fsavail),
          mount: mount,
          removable: isRemovable && !optical,
          optical: optical,
          icon: optical ? "drive-optical" : (isRemovable ? "drive-removable-media" : "drive-harddisk"),
          kind: optical ? "CD Drive" : (isRemovable ? "Removable Disk" : "Local Disk")
        })
      }
      var children = node.children || []
      for (var c = 0; c < children.length; c++) visit(children[c], isRemovable)
    }
    var devices = (json && json.blockdevices) || []
    for (var i = 0; i < devices.length; i++) {
      if (String(devices[i].name || "").indexOf("zram") === 0 || String(devices[i].name || "").indexOf("loop") === 0) continue
      visit(devices[i], false)
    }
    out.sort(function(a, b) {
      if (a.mount === "/") return -1
      if (b.mount === "/") return 1
      return a.name.localeCompare(b.name)
    })
    return out
  }
  Timer { interval: 4000; repeat: true; running: true; triggeredOnStart: true; onTriggered: explorerApp.refreshDrives() }

  // ------------------------------------------------------------ recycle bin
  // trash file name -> original path, from `gio trash --list`.
  property var trashOrigins: ({})
  property int trashCount: 0
  function refreshTrash() {
    explorerApp.run(["gio", "trash", "--list"], function(code, out) {
      var map = {}
      var count = 0
      var lines = String(out).split("\n")
      for (var i = 0; i < lines.length; i++) {
        var tab = lines[i].indexOf("\t")
        if (tab === -1) continue
        var uri = lines[i].slice(0, tab)
        var name = uri.replace(/^trash:\/\/\//, "")
        try { name = decodeURIComponent(name) } catch (e) {}
        map[name] = lines[i].slice(tab + 1)
        count++
      }
      explorerApp.trashOrigins = map
      explorerApp.trashCount = count
    })
  }

  // -------------------------------------------------------------- favorites
  // GTK bookmarks: the same list Files, Folio and file dialogs show.
  readonly property string bookmarksPath: explorerApp.configHome + "/gtk-3.0/bookmarks"
  property var favorites: []
  FileView {
    id: bookmarksFile
    path: explorerApp.bookmarksPath
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      var list = []
      var lines = text().split("\n")
      for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (line.indexOf("file://") !== 0) continue
        var space = line.indexOf(" ")
        var uri = space === -1 ? line : line.slice(0, space)
        var path = uri.slice(7)
        try { path = decodeURIComponent(path) } catch (e) {}
        list.push({ path: path, name: space === -1 ? Xp.fileName(path) : line.slice(space + 1) })
      }
      explorerApp.favorites = list
    }
    onLoadFailed: explorerApp.favorites = []
  }
  function addFavorite(path) {
    for (var i = 0; i < explorerApp.favorites.length; i++) if (explorerApp.favorites[i].path === path) return
    var line = "file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")
    explorerApp.run(["bash", "-c", 'mkdir -p -- "$(dirname -- "$1")" && printf "%s\\n" "$2" >> "$1"', "lunaxp", explorerApp.bookmarksPath, line])
  }
}
