import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import "Xp.js" as Xp

// One Explorer window: menu bar, toolbar, address bar, the task pane (or the
// Folders / Search bar) and the file list, laid out to XP's measurements:
// 22 px menu bar, 38 px toolbar, 22 px address bar, 208 px task pane.
FloatingWindow {
  id: win

  property var app
  property string initialPath: ""
  property string initialSelect: ""
  signal windowFinished()

  title: location === "" ? "Explorer" : app.displayName(location)
  implicitWidth: 800
  implicitHeight: 600
  color: Xp.face

  onClosed: win.windowFinished()
  function closeWindow() {
    win.visible = false
    win.windowFinished()
  }

  // ================================================================ state
  property string location: ""
  property var backStack: []
  property var forwardStack: []
  property string explorerBar: ""          // "", "folders", "search"
  readonly property alias overlay: root

  readonly property bool isComputer: location === Xp.COMPUTER
  readonly property bool isTrash: location === Xp.TRASH
  readonly property bool isSearch: location === Xp.SEARCH
  readonly property bool isFolder: location !== "" && !Xp.isVirtual(location)
  readonly property bool canWrite: isFolder
  readonly property string folderPath: isTrash ? app.trashFiles : (isFolder ? location : "")

  readonly property string viewMode: {
    var views = app.settings.views || {}
    return views[location] || app.settings.view || "tiles"
  }
  function setView(mode) {
    var views = Object.assign({}, app.settings.views || {})
    views[win.location] = mode
    // Keep the per-folder list small: the most recent 200 folders.
    var keys = Object.keys(views)
    if (keys.length > 200) delete views[keys[0]]
    app.setSetting("views", views)
    app.setSetting("view", mode)
  }

  // ------------------------------------------------------------- selection
  property var selected: ({})
  property int selectionVersion: 0
  property int selectionCount: 0
  property int anchorIndex: -1
  property int currentIndex: -1
  property string renamingPath: ""
  property string pendingSelect: ""
  property bool pendingRename: false
  property string pressedSinglePath: ""
  property string lastClickPath: ""
  property real lastClickTime: 0

  function isSelected(path) { return win.selected[path] === true }
  function setSelection(paths) {
    var next = {}
    for (var i = 0; i < paths.length; i++) next[paths[i]] = true
    win.selected = next
    win.selectionCount = paths.length
    win.selectionVersion++
  }
  function selectOnly(path) { win.setSelection(path ? [path] : []) }
  function clearSelection() { win.setSelection([]) }
  function toggleSelected(path) {
    var next = Object.assign({}, win.selected)
    if (next[path]) delete next[path]; else next[path] = true
    win.selected = next
    win.selectionCount = Object.keys(next).length
    win.selectionVersion++
  }
  function selectedPaths() {
    var out = []
    var n = win.itemCount()
    for (var i = 0; i < n; i++) {
      var p = win.pathAt(i)
      if (win.selected[p]) out.push(p)
    }
    return out
  }
  function selectAll() {
    var all = []
    var n = win.itemCount()
    for (var i = 0; i < n; i++) all.push(win.pathAt(i))
    win.setSelection(all)
  }
  function invertSelection() {
    var out = []
    var n = win.itemCount()
    for (var i = 0; i < n; i++) {
      var p = win.pathAt(i)
      if (!win.selected[p]) out.push(p)
    }
    win.setSelection(out)
  }

  // ================================================================ models
  function fileUrl(path) {
    return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
  }

  readonly property int sortField: sortKey === "size" ? FolderListModel.Size
                                 : sortKey === "type" ? FolderListModel.Type
                                 : sortKey === "modified" ? FolderListModel.Time
                                 : FolderListModel.Name
  property string sortKey: "name"
  property bool sortReversed: false
  function sortBy(key) {
    if (key !== "name" && key !== "size" && key !== "type" && key !== "modified") return
    if (win.sortKey === key) win.sortReversed = !win.sortReversed
    else { win.sortKey = key; win.sortReversed = key === "modified" || key === "size" }
  }

  FolderListModel {
    id: folderModel
    folder: win.folderPath !== "" ? win.fileUrl(win.folderPath) : ""
    showDirsFirst: true
    showDotAndDotDot: false
    showHidden: !!win.app.settings.showHidden
    sortCaseSensitive: false
    caseSensitive: false
    sortField: win.sortField
    sortReversed: win.sortReversed
    onCountChanged: win.applyPending()
    onStatusChanged: if (status === FolderListModel.Ready) win.applyPending()
  }

  ListModel { id: searchModel }

  readonly property var model: isSearch ? searchModel : folderModel

  // My Computer's sections, and its items in order.
  property var existing: ({})
  readonly property var computerSections: {
    var stored = []
    if (win.existing.publicShare)
      stored.push({ path: app.dirs.publicShare, name: "Shared Documents", icon: app.asset("folder.png"), folder: true })
    if (win.existing.documents)
      stored.push({ path: app.dirs.documents, name: app.userTitle + "'s Documents", icon: app.asset("folder.png"), folder: true })
    var disks = []
    var removable = []
    for (var i = 0; i < app.drives.length; i++) {
      var d = app.drives[i]
      var item = { path: d.mount !== "" ? d.mount : "device:" + d.device, name: d.name, icon: app.tango(d.icon), drive: d }
      if (d.removable || d.optical) removable.push(item); else disks.push(item)
    }
    return [{ title: "Files Stored on This Computer", items: stored },
            { title: "Hard Disk Drives", items: disks },
            { title: "Devices with Removable Storage", items: removable }]
  }
  readonly property var computerItems: {
    var out = []
    for (var s = 0; s < computerSections.length; s++) out = out.concat(computerSections[s].items)
    return out
  }
  function computerItem(path) {
    for (var i = 0; i < win.computerItems.length; i++) if (win.computerItems[i].path === path) return win.computerItems[i]
    return null
  }

  function itemCount() {
    if (win.isComputer) return win.computerItems.length
    return win.model ? win.model.count : 0
  }
  function pathAt(i) {
    if (win.isComputer) return win.computerItems[i] ? win.computerItems[i].path : ""
    if (win.isSearch) return i < searchModel.count ? searchModel.get(i).filePath : ""
    return folderModel.get(i, "filePath") || ""
  }
  // { name, path, isDir, size, modified } for row i.
  function rowAt(i) {
    if (win.isSearch) {
      var r = searchModel.get(i)
      return r ? { name: r.fileName, path: r.filePath, isDir: r.fileIsDir, size: r.fileSize, modified: r.fileModified } : null
    }
    if (i < 0 || i >= folderModel.count) return null
    return { name: folderModel.get(i, "fileName"), path: folderModel.get(i, "filePath"), isDir: folderModel.get(i, "fileIsDir"),
             size: folderModel.get(i, "fileSize"), modified: folderModel.get(i, "fileModified") }
  }
  function indexOfPath(path) {
    var n = win.itemCount()
    for (var i = 0; i < n; i++) if (win.pathAt(i) === path) return i
    return -1
  }
  function rowForPath(path) {
    var i = win.indexOfPath(path)
    return i === -1 ? null : win.rowAt(i)
  }

  function applyPending() {
    if (win.pendingSelect === "") return
    var i = win.indexOfPath(win.pendingSelect)
    if (i === -1) return
    var path = win.pendingSelect
    win.pendingSelect = ""
    win.selectOnly(path)
    win.currentIndex = i
    win.anchorIndex = i
    Qt.callLater(function() { if (content.view) content.view.positionAt(i) })
    if (win.pendingRename) {
      win.pendingRename = false
      win.renamingPath = path
    }
  }

  // ---------------------------------------------------- names and icons
  function displayNameFor(name, isDir) {
    if (!isDir && app.settings.hideExtensions) {
      var s = Xp.suffixOf(name)
      if (s !== "" && Xp.TYPES[s]) return Xp.baseNameOf(name)
    }
    return name
  }
  function typeFor(name, isDir) { return Xp.typeName(name, isDir) }
  function iconFor(name, path, isDir) {
    if (isDir) return app.folderIcon(path)
    return app.tango(Xp.fileIcon(name))
  }
  function isCut(path) { return app.clipboard.cut && app.clipboard.paths.indexOf(path) !== -1 }
  function originFor(name) { return app.trashOrigins[name] || "" }

  // ============================================================ navigation
  function navigate(target, select) {
    var to = app.normalize(target)
    if (Xp.isVirtual(to)) { win.commit(to, true, select || ""); return }
    app.run(["bash", "-c", '[[ -e $1 ]] || exit 2; [[ -d $1 ]] || exit 4; [[ -r $1 && -x $1 ]] || exit 3; exit 0', "lunaxp", to],
      function(code) {
        if (code === 0) win.commit(to, true, select || "")
        else if (code === 4) win.openFile(to)
        else if (code === 3) win.message({ title: Xp.fileName(to) || to, icon: "error",
                                         text: to + " is not accessible.\n\nAccess is denied." })
        else win.message({ title: Xp.fileName(to) || to, icon: "error",
                           text: "Explorer cannot find '" + target + "'. Check the spelling and try again." })
      })
  }
  function commit(to, addHistory, select) {
    if (addHistory && win.location !== "" && win.location !== to) {
      var back = win.backStack.slice()
      back.push(win.location)
      if (back.length > 50) back.shift()
      win.backStack = back
      win.forwardStack = []
    }
    win.location = to
    win.renamingPath = ""
    win.clearSelection()
    win.currentIndex = -1
    win.anchorIndex = -1
    win.pendingSelect = select || ""
    win.pendingRename = false
    if (to === Xp.COMPUTER) { app.refreshDrives(); win.probeComputerFolders() }
    if (to === Xp.TRASH) app.refreshTrash()
    if (win.pendingSelect !== "") Qt.callLater(win.applyPending)
    Qt.callLater(function() { if (content.view) content.view.forceActiveFocus() })
  }
  function goBack(steps) {
    var n = steps || 1
    if (win.backStack.length < n) return
    var back = win.backStack.slice()
    var forward = win.forwardStack.slice()
    var target = ""
    forward.push(win.location)
    for (var i = 0; i < n; i++) {
      target = back.pop()
      if (i < n - 1) forward.push(target)
    }
    win.backStack = back
    win.forwardStack = forward
    win.commit(target, false, "")
  }
  function goForward(steps) {
    var n = steps || 1
    if (win.forwardStack.length < n) return
    var back = win.backStack.slice()
    var forward = win.forwardStack.slice()
    var target = ""
    back.push(win.location)
    for (var i = 0; i < n; i++) {
      target = forward.pop()
      if (i < n - 1) back.push(target)
    }
    win.backStack = back
    win.forwardStack = forward
    win.commit(target, false, "")
  }
  readonly property bool canGoUp: location !== Xp.COMPUTER && location !== ""
  function goUp() {
    if (!win.canGoUp) return
    var from = win.location
    if (Xp.isVirtual(from)) { win.navigate(Xp.COMPUTER); return }
    var parent = Xp.parentOf(from)
    win.navigate(parent === "" ? Xp.COMPUTER : parent, from)
  }
  function refresh() {
    if (win.isComputer) { app.refreshDrives(); win.probeComputerFolders(); return }
    if (win.isTrash) app.refreshTrash()
    if (win.isSearch) { win.startSearch(win.searchName, win.searchPhrase); return }
    var keep = win.selectedPaths()
    var f = folderModel.folder
    folderModel.folder = ""
    folderModel.folder = f
    win.setSelection(keep)
  }

  function probeComputerFolders() {
    app.run(["bash", "-c", '[[ -d $1 ]] && echo publicShare; [[ -d $2 ]] && echo documents; exit 0', "lunaxp",
             app.dirs.publicShare, app.dirs.documents], function(code, out) {
      var found = {}
      String(out).split("\n").forEach(function(k) { if (k !== "") found[k] = true })
      win.existing = found
    })
  }

  // Address bar text: a special name, a path, or a web address.
  function navigateText(text) {
    var t = String(text || "").trim()
    if (t === "") return
    var names = { "my computer": Xp.COMPUTER, "recycle bin": Xp.TRASH, "my documents": app.dirs.documents,
                  "my pictures": app.dirs.pictures, "my music": app.dirs.music, "my videos": app.dirs.videos,
                  "desktop": app.dirs.desktop, "shared documents": app.dirs.publicShare }
    var lower = t.toLowerCase()
    if (names[lower]) { win.navigate(names[lower]); return }
    if (/^[a-zA-Z][a-zA-Z0-9+.-]*:\/\//.test(t) && t.indexOf("file://") !== 0 && t !== Xp.COMPUTER && t !== Xp.TRASH) {
      app.detach(["xdg-open", t]); return
    }
    if (/^www\./i.test(t)) { app.detach(["xdg-open", "https://" + t]); return }
    if (t.charAt(0) !== "/" && t.charAt(0) !== "~" && t.indexOf("file://") !== 0 && win.isFolder) t = Xp.joinPath(win.location, t)
    win.navigate(t)
  }

  // =============================================================== opening
  function openFile(path) {
    if (Xp.suffixOf(path) === "desktop") app.detach(["gio", "launch", path])
    else app.detach(["xdg-open", path])
  }
  function openRow(row) {
    if (!row) return
    if (win.isTrash) { win.showProperties(); return }
    if (row.isDir) win.navigate(row.path)
    else win.openFile(row.path)
  }
  function openIndex(i) {
    renameTimer.stop()
    if (win.isComputer) { var item = win.computerItems[i]; if (item) win.openComputerItem(item); return }
    win.openRow(win.rowAt(i))
  }
  function openSelection() {
    if (win.isComputer) {
      var paths = win.selectedPaths()
      if (paths.length > 0) win.openComputerItem(win.computerItem(paths[0]))
      return
    }
    var sel = win.selectedPaths()
    var folder = null
    for (var i = 0; i < sel.length; i++) {
      var row = win.rowForPath(sel[i])
      if (!row) continue
      if (row.isDir) { if (!folder) folder = row } else if (!win.isTrash) win.openFile(row.path)
    }
    if (folder) win.openRow(folder)
    else if (win.isTrash && sel.length > 0) win.showProperties()
  }
  function openComputerItem(item) {
    if (!item) return
    if (item.drive && item.drive.mount === "") {
      // Not mounted yet: mount it (udisks asks for a password if needed).
      app.run(["udisksctl", "mount", "--no-user-interaction", "-b", item.drive.device], function(code, out, err) {
        if (code === 0) {
          var m = String(out).match(/ at (\/.*?)\.?\s*$/m)
          app.refreshDrives()
          if (m) win.navigate(m[1])
          return
        }
        app.run(["udisksctl", "mount", "-b", item.drive.device], function(code2, out2, err2) {
          app.refreshDrives()
          var m2 = String(out2).match(/ at (\/.*?)\.?\s*$/m)
          if (code2 === 0 && m2) win.navigate(m2[1])
          else win.message({ title: item.name, icon: "error", text: item.name + " is not accessible.\n\n" + (String(err2).trim() || "The device could not be mounted.") })
        })
      })
      return
    }
    win.navigate(item.path)
  }

  // ============================================================== clicking
  function itemPressed(index, path, modifiers, button) {
    if (win.renamingPath !== "" && win.renamingPath !== path) return
    var ctrl = modifiers & Qt.ControlModifier
    var shift = modifiers & Qt.ShiftModifier
    var idx = index >= 0 ? index : win.indexOfPath(path)
    win.pressedSinglePath = ""
    if (button === Qt.RightButton) {
      if (!win.isSelected(path)) { win.selectOnly(path); win.anchorIndex = idx }
      win.currentIndex = idx
      return
    }
    var now = Date.now()
    if (ctrl) {
      win.toggleSelected(path)
      win.anchorIndex = idx
    } else if (shift && win.anchorIndex >= 0) {
      var a = Math.min(win.anchorIndex, idx)
      var b = Math.max(win.anchorIndex, idx)
      var range = []
      for (var i = a; i <= b; i++) range.push(win.pathAt(i))
      win.setSelection(range)
    } else if (win.isSelected(path) && win.selectionCount > 1) {
      win.pressedSinglePath = path
    } else {
      // A second, slower click on the only selected item renames it.
      if (win.isSelected(path) && win.selectionCount === 1 && win.lastClickPath === path &&
          now - win.lastClickTime > 600 && (win.isFolder || win.isSearch)) {
        renameTimer.path = path
        renameTimer.restart()
      }
      win.selectOnly(path)
      win.anchorIndex = idx
    }
    win.currentIndex = idx
    win.lastClickPath = path
    win.lastClickTime = now
  }
  function itemReleased(index, path, modifiers) {
    if (win.pressedSinglePath === path) { win.selectOnly(path); win.anchorIndex = index }
    win.pressedSinglePath = ""
  }
  Timer {
    id: renameTimer
    property string path: ""
    interval: 450
    onTriggered: if (win.selectionCount === 1 && win.isSelected(path)) win.renamingPath = path
  }
  function backgroundPressed(modifiers, button) {
    if (!(modifiers & (Qt.ControlModifier | Qt.ShiftModifier))) win.clearSelection()
    win.lastClickPath = ""
  }

  // ============================================================== renaming
  function startRename() {
    if (!(win.isFolder || win.isSearch)) return
    var sel = win.selectedPaths()
    if (sel.length !== 1) return
    win.renamingPath = sel[0]
  }
  function cancelRename() {
    win.renamingPath = ""
    if (content.view) content.view.forceActiveFocus()
  }
  function commitRename(path, newName) {
    if (win.renamingPath !== path) return
    win.renamingPath = ""
    if (content.view) content.view.forceActiveFocus()
    var name = String(newName)
    var old = Xp.fileName(path)
    if (name === old || name.trim() === "") return
    if (name.indexOf("/") !== -1 || name === "." || name === "..") {
      win.message({ title: "Rename", icon: "error", text: "A file name cannot contain the following character:\n/" })
      return
    }
    var dir = Xp.parentOf(path)
    var target = Xp.joinPath(dir, name)
    app.run(["bash", "-c", '[[ -e $2 || -L $2 ]] && exit 3; mv -n -- "$1" "$2"', "lunaxp", path, target], function(code, out, err) {
      if (code === 0) {
        win.pendingSelect = target
        win.applyPending()
        if (win.isSearch) win.replaceSearchPath(path, target, name)
      } else if (code === 3) {
        win.message({ title: "Error Renaming File or Folder", icon: "error",
                      text: "Cannot rename " + old + ": A file with the name you specified already exists. Specify a different file name." })
      } else {
        win.message({ title: "Error Renaming File or Folder", icon: "error", text: "Cannot rename " + old + ": " + (String(err).trim() || "Access is denied.") })
      }
    })
  }

  function newFolder() {
    if (!win.canWrite) return
    app.run(["bash", "-c", 'n="New Folder"; i=2; while [[ -e $1/$n || -L $1/$n ]]; do n="New Folder ($i)"; i=$((i+1)); done; mkdir -- "$1/$n" && printf "%s" "$1/$n"',
             "lunaxp", win.location === "/" ? "" : win.location], function(code, out, err) {
      if (code !== 0) {
        win.message({ title: "Error Creating Folder", icon: "error", text: "Unable to create the folder 'New Folder'.\n\n" + (String(err).trim() || "Access is denied.") })
        return
      }
      win.pendingSelect = String(out)
      win.pendingRename = true
      win.applyPending()
    })
  }

  // ============================================================== deleting
  function deleteSelection(permanent) {
    if (win.isComputer) return
    var paths = win.selectedPaths()
    if (paths.length === 0) return
    var forever = permanent || win.isTrash
    var first = win.rowForPath(paths[0])
    var name = first ? first.name : Xp.fileName(paths[0])
    var folder = first && first.isDir
    var spec = { buttons: ["Yes", "No"], icon: forever ? "delete" : "recycle" }
    if (paths.length === 1) {
      spec.title = folder ? "Confirm Folder Delete" : "Confirm File Delete"
      spec.text = forever ? "Are you sure you want to delete '" + name + "'" + (folder ? " and all of its contents?" : "?")
                : folder ? "Are you sure you want to remove the folder '" + name + "' and move all its contents to the Recycle Bin?"
                : "Are you sure you want to send '" + name + "' to the Recycle Bin?"
    } else {
      spec.title = "Confirm Multiple File Delete"
      spec.text = forever ? "Are you sure you want to delete these " + paths.length + " items?"
                          : "Are you sure you want to send these " + paths.length + " items to the Recycle Bin?"
    }
    spec.onResult = function(button) {
      if (button !== "Yes") return
      var argv
      if (win.isTrash) {
        // A trashed item is files/<name> plus info/<name>.trashinfo.
        argv = ["bash", "-c", 'info=${XDG_DATA_HOME:-$HOME/.local/share}/Trash/info; for p in "$@"; do rm -rf -- "$p" "$info/${p##*/}.trashinfo" || exit 1; done', "lunaxp"].concat(paths)
      } else if (forever) {
        argv = ["rm", "-rf", "--"].concat(paths)
      } else {
        argv = ["gio", "trash", "--"].concat(paths)
      }
      app.run(argv, function(code, out, err) {
        app.refreshTrash()
        if (win.isSearch) win.removeSearchPaths(paths)
        if (code === 0) return
        var why = String(err).trim()
        if (!forever && /not supported|Unable to find or create trash|Trash/i.test(why)) {
          // No Recycle Bin on this drive (tmpfs, some USB sticks): offer to delete for good.
          app.run(["bash", "-c", 'for p in "$@"; do [[ -e $p || -L $p ]] && printf "%s\\n" "$p"; done; exit 0', "lunaxp"].concat(paths),
            function(c2, left) {
              var remaining = String(left).split("\n").filter(function(l) { return l !== "" })
              if (remaining.length === 0) return
              win.message({
                title: remaining.length === 1 ? "Confirm File Delete" : "Confirm Multiple File Delete", icon: "delete", buttons: ["Yes", "No"],
                text: remaining.length === 1 ? "'" + Xp.fileName(remaining[0]) + "' cannot be moved to the Recycle Bin. Do you want to delete it permanently?"
                                             : "These " + remaining.length + " items cannot be moved to the Recycle Bin. Do you want to delete them permanently?",
                onResult: function(button) {
                  if (button !== "Yes") return
                  app.run(["rm", "-rf", "--"].concat(remaining), function(c3, o3, e3) {
                    if (win.isSearch) win.removeSearchPaths(remaining)
                    if (c3 !== 0) win.message({ title: "Error Deleting File or Folder", icon: "error",
                                                text: "Cannot delete " + Xp.fileName(remaining[0]) + ": " + (String(e3).trim() || "Access is denied.") })
                  })
                }
              })
            })
          return
        }
        win.message({ title: "Error Deleting File or Folder", icon: "error",
                      text: "Cannot delete " + name + ": " + (why.split("\n")[0] || "Access is denied.") })
      })
    }
    win.message(spec)
  }

  // ===================================================== copy, cut, paste
  function copySelection(cut) {
    if (win.isComputer || win.isTrash) return
    var paths = win.selectedPaths()
    if (paths.length > 0) app.setClipboard(paths, cut)
  }
  readonly property bool canPaste: canWrite
  function paste() {
    if (!win.canPaste) return
    if (app.clipboard.paths.length > 0) {
      var cut = app.clipboard.cut
      win.transfer(cut ? "move" : "copy", app.clipboard.paths, win.location, function() { if (cut) app.clearClipboard() })
      return
    }
    // Files another app copied (Folio, a browser download list...).
    app.run(["bash", "-c", 'wl-paste -n -t x-special/gnome-copied-files 2>/dev/null || { echo copy; wl-paste -n -t text/uri-list 2>/dev/null; }'],
      function(code, out) {
        var lines = String(out).split(/\r?\n/)
        var mode = lines[0] === "cut" ? "move" : "copy"
        var paths = []
        for (var i = 1; i < lines.length; i++) {
          var l = lines[i].trim()
          if (l.indexOf("file://") !== 0) continue
          var p = l.slice(7)
          try { p = decodeURIComponent(p) } catch (e) {}
          paths.push(p)
        }
        if (paths.length > 0) win.transfer(mode, paths, win.location, null)
      })
  }
  function chooseFolderAndTransfer(mode) {
    var paths = win.selectedPaths()
    if (paths.length === 0) return
    app.run(["zenity", "--file-selection", "--directory", "--title", mode === "copy" ? "Copy Items" : "Move Items",
             "--filename", (win.isFolder ? win.location : app.home) + "/"], function(code, out) {
      var dest = String(out).trim()
      if (code === 0 && dest !== "") win.transfer(mode, paths, dest, null)
    })
  }

  // Copies or moves without ever overwriting: a copy into the same folder
  // becomes "Copy of <name>", as in XP; a move onto an existing name is skipped.
  readonly property string transferScript: '
mode=$1; dest=$2; shift 2
[[ $dest == / ]] && dest=""
status=0
for src in "$@"; do
  name=${src##*/}
  if [[ ! -e $src && ! -L $src ]]; then printf "missing\\t%s\\n" "$src"; status=1; continue; fi
  parent=${src%/*}
  if [[ $mode == move && "$parent" == "$dest" ]]; then continue; fi
  case "$dest/" in "$src"/*) printf "inside\\t%s\\n" "$src"; status=1; continue ;; esac
  target=$dest/$name
  if [[ -e $target || -L $target ]]; then
    if [[ $mode == move ]]; then printf "exists\\t%s\\n" "$src"; status=1; continue; fi
    target="$dest/Copy of $name"; n=2
    while [[ -e $target || -L $target ]]; do target="$dest/Copy ($n) of $name"; n=$((n+1)); done
  fi
  if [[ $mode == copy ]]; then cp -a --reflink=auto -- "$src" "$target"; else mv -n -- "$src" "$target"; fi || { printf "failed\\t%s\\n" "$src"; status=1; continue; }
  printf "done\\t%s\\n" "$target"
done
exit $status'

  property var transferRunner: null
  function transfer(mode, paths, dest, onSuccess) {
    if (paths.length === 0 || win.transferRunner) return
    progress.verb = mode === "copy" ? "Copying" : "Moving"
    progress.what = paths.length === 1 ? Xp.fileName(paths[0]) : paths.length + " items"
    progress.from = Xp.fileName(Xp.parentOf(paths[0])) || "/"
    progress.to = Xp.fileName(dest) || "/"
    progressDelay.restart()
    win.transferRunner = app.run(["bash", "-c", win.transferScript, "lunaxp", mode, dest].concat(paths), function(code, out, err) {
      win.transferRunner = null
      progressDelay.stop()
      progress.shown = false
      var done = []
      var problems = []
      String(out).split("\n").forEach(function(line) {
        var tab = line.indexOf("\t")
        if (tab === -1) return
        var kind = line.slice(0, tab)
        var what = Xp.fileName(line.slice(tab + 1))
        if (kind === "done") done.push(line.slice(tab + 1))
        else if (kind === "exists") problems.push("Cannot move " + what + ": a file or folder with that name already exists in the destination.")
        else if (kind === "inside") problems.push("Cannot " + mode + " " + what + ": The destination folder is a subfolder of the source folder.")
        else if (kind === "missing") problems.push("Cannot " + mode + " " + what + ": Cannot find the specified file.")
        else if (kind === "failed") problems.push("Cannot " + mode + " " + what + ": " + (String(err).trim().split("\n")[0] || "Access is denied."))
      })
      if (done.length > 0 && dest === win.location) {
        win.pendingSelect = done[0]
        win.applyPending()
      }
      if (problems.length > 0) {
        win.message({ title: "Error " + (mode === "copy" ? "Copying" : "Moving") + " File or Folder", icon: "error",
                      text: problems.slice(0, 4).join("\n") + (problems.length > 4 ? "\n..." : "") })
      } else if (typeof onSuccess === "function") onSuccess()
    })
  }
  Timer { id: progressDelay; interval: 600; onTriggered: progress.shown = true }

  // ============================================================ recycle bin
  function emptyTrash() {
    if (app.trashCount === 0 && folderModel.count === 0) return
    win.message({
      title: "Confirm Multiple File Delete", icon: "delete", buttons: ["Yes", "No"],
      text: "Are you sure you want to delete all of the items in the Recycle Bin?",
      onResult: function(button) {
        if (button === "Yes") app.run(["gio", "trash", "--empty"], function() { app.refreshTrash() })
      }
    })
  }
  function restore(paths) {
    var uris = paths.map(function(p) { return "trash:///" + encodeURIComponent(Xp.fileName(p)) })
    if (uris.length === 0) return
    app.run(["bash", "-c", 'status=0; for u in "$@"; do gio trash --restore "$u" || status=1; done; exit $status', "lunaxp"].concat(uris),
      function(code, out, err) {
        app.refreshTrash()
        if (code !== 0) win.message({ title: "Restore", icon: "error", text: "Some items could not be restored.\n\n" + String(err).trim().split("\n")[0] })
      })
  }
  function restoreAll() {
    var all = []
    for (var i = 0; i < folderModel.count; i++) all.push(folderModel.get(i, "filePath"))
    win.restore(all)
  }

  // ================================================================ search
  property string searchName: ""
  property string searchPhrase: ""
  property string searchRoot: app.home
  property bool searching: false
  property string searchStatus: ""
  property int searchFound: 0

  readonly property string searchScript: '
root=$1; name=$2; phrase=$3; hidden=$4
filters=()
[[ -n $name ]] && filters+=(-iname "*${name}*")
[[ -n $phrase ]] && filters+=(-type f -exec grep -qiF -e "$phrase" -- {} ";")
if [[ $hidden == 1 ]]; then
  find "$root" -mindepth 1 "${filters[@]}" -printf "%y\\t%s\\t%T@\\t%p\\n" 2>/dev/null
else
  find "$root" -mindepth 1 -name ".*" -prune -o "${filters[@]}" -printf "%y\\t%s\\t%T@\\t%p\\n" 2>/dev/null
fi | head -n 5000'

  Process {
    id: searchProcess
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).split("\t")
        if (parts.length < 4) return
        var path = parts.slice(3).join("\t")
        searchModel.append({ fileName: Xp.fileName(path), filePath: path, fileIsDir: parts[0] === "d",
                             fileSize: Number(parts[1]), fileModified: new Date(Number(parts[2]) * 1000) })
        win.searchFound++
      }
    }
    onExited: {
      win.searching = false
      win.searchStatus = win.searchFound === 0 ? "Search is complete. There are no results to display."
                       : "Search is complete. There " + (win.searchFound === 1 ? "is 1 file" : "are " + win.searchFound + " files") + " found."
    }
  }
  function startSearch(name, phrase) {
    if (searchProcess.running) searchProcess.running = false
    win.searchName = String(name || "")
    win.searchPhrase = String(phrase || "")
    if (win.isFolder) win.searchRoot = win.location
    searchModel.clear()
    win.searchFound = 0
    win.searching = true
    win.searchStatus = "Searching..."
    if (!win.isSearch) win.commit(Xp.SEARCH, true, "")
    searchProcess.command = ["bash", "-c", win.searchScript, "lunaxp", win.searchRoot, win.searchName, win.searchPhrase,
                             app.settings.showHidden ? "1" : "0"]
    searchProcess.running = true
  }
  function stopSearch() { searchProcess.running = false }
  function removeSearchPaths(paths) {
    for (var i = searchModel.count - 1; i >= 0; i--) if (paths.indexOf(searchModel.get(i).filePath) !== -1) searchModel.remove(i)
  }
  function replaceSearchPath(oldPath, newPath, newName) {
    for (var i = 0; i < searchModel.count; i++) {
      if (searchModel.get(i).filePath === oldPath) {
        searchModel.setProperty(i, "filePath", newPath)
        searchModel.setProperty(i, "fileName", newName)
        win.selectOnly(newPath)
        return
      }
    }
  }
  function toggleBar(which) {
    win.explorerBar = win.explorerBar === which ? "" : which
    if (which === "search" && win.explorerBar === "search") {
      if (win.isFolder) win.searchRoot = win.location
      Qt.callLater(function() { if (searchPaneLoader.item) searchPaneLoader.item.focusName() })
    }
  }

  // ============================================================ properties
  property var propertiesInfo: null
  function showProperties() {
    var sel = win.selectedPaths()
    if (win.isComputer) {
      var item = sel.length > 0 ? win.computerItem(sel[0]) : null
      if (!item) { app.detach(["omarchy-launch-about"]); return }
      if (item.drive) {
        var d = item.drive
        win.propertiesInfo = { kind: "drive", name: d.name, icon: app.tango(d.icon), type: d.kind, fstype: d.fstype,
                               capacity: d.size, free: d.free >= 0 ? d.free : undefined,
                               used: d.free >= 0 ? Math.max(0, d.size - d.free) : undefined }
        return
      }
      sel = [item.path]
    }
    var paths = sel.length > 0 ? sel : (win.isFolder ? [win.location] : [])
    if (paths.length === 0) return
    if (paths.length > 1) {
      win.propertiesInfo = { kind: "multi", name: paths.length + " items", icon: app.asset("folder.png"),
                             type: "Multiple Types", location: "All in " + Xp.parentOf(paths[0]), loading: true }
      app.run(["bash", "-c", 'du -sb --apparent-size -- "$@" 2>/dev/null | awk "{s+=\\$1} END {print s+0}"; find "$@" -type f 2>/dev/null | wc -l; find "$@" -type d 2>/dev/null | wc -l', "lunaxp"].concat(paths),
        function(code, out) {
          var v = String(out).trim().split("\n")
          if (!win.propertiesInfo) return
          win.propertiesInfo = Object.assign({}, win.propertiesInfo, { size: Number(v[0]), files: Number(v[1]), folders: Number(v[2]), loading: false })
        })
      return
    }
    var path = paths[0]
    var row = win.rowForPath(path)
    var name = path === win.location ? app.displayName(path) : (row ? row.name : Xp.fileName(path))
    var shownLocation = win.isTrash ? Xp.parentOf(win.originFor(Xp.fileName(path))) : Xp.parentOf(path)
    win.propertiesInfo = { kind: "file", name: name, icon: win.iconFor(Xp.fileName(path), path, row ? row.isDir : true),
                           type: "", location: shownLocation, loading: true }
    app.run(["bash", "-c", 'p=$1; stat -L -c "%s\t%Y\t%X\t%F" -- "$p" || exit 1; [[ -w $p ]] && echo writable || echo readonly; if [[ -d $p ]]; then du -sb --apparent-size -- "$p" 2>/dev/null | cut -f1; find "$p" -mindepth 1 -type f 2>/dev/null | wc -l; find "$p" -mindepth 1 -type d 2>/dev/null | wc -l; fi', "lunaxp", path],
      function(code, out) {
        if (!win.propertiesInfo || code !== 0) return
        var v = String(out).trim().split("\n")
        var st = v[0].split("\t")
        var isDir = st[3] === "directory"
        var info = Object.assign({}, win.propertiesInfo, {
          kind: isDir ? "folder" : "file",
          type: isDir ? "File Folder" : Xp.typeName(Xp.fileName(path), false),
          modified: Xp.formatLong(new Date(Number(st[1]) * 1000)),
          accessed: Xp.formatLong(new Date(Number(st[2]) * 1000)),
          readOnly: v[1] === "readonly",
          hidden: Xp.fileName(path).charAt(0) === ".",
          loading: false
        })
        if (isDir) { info.size = Number(v[2]); info.files = Number(v[3]); info.folders = Number(v[4]) }
        else info.size = Number(st[0])
        win.propertiesInfo = info
      })
  }

  // ================================================================= menus
  function bar(which) { return { text: which === "search" ? "Search" : "Folders", checked: win.explorerBar === which,
                                 shortcut: which === "search" ? "Ctrl+E" : "", action: function() { win.toggleBar(which) } } }
  function viewItems() {
    var modes = [["thumbnails", "Thumbnails"], ["tiles", "Tiles"], ["icons", "Icons"], ["list", "List"], ["details", "Details"]]
    return modes.map(function(m) {
      return { text: m[1], radio: true, checked: win.viewMode === m[0], action: function() { win.setView(m[0]) } }
    })
  }
  function arrangeItems() {
    var keys = [["name", "Name"], ["size", "Size"], ["type", "Type"], ["modified", "Modified"]]
    return keys.map(function(k) {
      return { text: k[1], radio: true, checked: win.sortKey === k[0], enabled: !win.isComputer && !win.isSearch,
               action: function() { if (win.sortKey !== k[0]) win.sortBy(k[0]) } }
    })
  }
  function selectionHasFolder() {
    var sel = win.selectedPaths()
    for (var i = 0; i < sel.length; i++) { var r = win.rowForPath(sel[i]); if (r && r.isDir) return true }
    return false
  }

  function menuFor(title) {
    var sel = win.selectionCount
    var fileish = (win.isFolder || win.isSearch) && sel > 0
    if (title === "File") {
      var items = []
      if (sel > 0) items.push({ text: "Open", bold: true, action: win.openSelection }, { separator: true })
      items.push({ text: "New", enabled: win.canWrite, items: [{ text: "Folder", action: win.newFolder }] })
      items.push({ separator: true })
      if (win.isTrash) {
        items.push({ text: "Restore", enabled: sel > 0, action: function() { win.restore(win.selectedPaths()) } })
        items.push({ text: "Empty Recycle Bin", enabled: app.trashCount > 0, action: win.emptyTrash })
      }
      items.push({ text: "Delete", enabled: sel > 0 && !win.isComputer, action: function() { win.deleteSelection(false) } })
      items.push({ text: "Rename", enabled: fileish && sel === 1, action: win.startRename })
      items.push({ text: "Properties", action: win.showProperties })
      items.push({ separator: true })
      items.push({ text: "Close", action: win.closeWindow })
      return items
    }
    if (title === "Edit") {
      return [
        { text: "Undo", shortcut: "Ctrl+Z", enabled: false },
        { separator: true },
        { text: "Cut", shortcut: "Ctrl+X", enabled: fileish, action: function() { win.copySelection(true) } },
        { text: "Copy", shortcut: "Ctrl+C", enabled: fileish, action: function() { win.copySelection(false) } },
        { text: "Paste", shortcut: "Ctrl+V", enabled: win.canPaste, action: win.paste },
        { separator: true },
        { text: "Copy To Folder...", enabled: fileish, action: function() { win.chooseFolderAndTransfer("copy") } },
        { text: "Move To Folder...", enabled: fileish, action: function() { win.chooseFolderAndTransfer("move") } },
        { separator: true },
        { text: "Select All", shortcut: "Ctrl+A", action: win.selectAll },
        { text: "Invert Selection", action: win.invertSelection }
      ]
    }
    if (title === "View") {
      return [
        { text: "Status Bar", checked: !!app.settings.statusBar, action: function() { app.setSetting("statusBar", !app.settings.statusBar) } },
        { text: "Explorer Bar", items: [win.bar("search"), win.bar("folders")] },
        { separator: true }
      ].concat(win.viewItems()).concat([
        { separator: true },
        { text: "Arrange Icons by", items: win.arrangeItems() },
        { separator: true },
        { text: "Go To", items: [
          { text: "Back", shortcut: "Alt+Left Arrow", enabled: win.backStack.length > 0, action: function() { win.goBack(1) } },
          { text: "Forward", shortcut: "Alt+Right Arrow", enabled: win.forwardStack.length > 0, action: function() { win.goForward(1) } },
          { text: "Up One Level", enabled: win.canGoUp, action: win.goUp },
          { separator: true },
          { text: "My Computer", action: function() { win.navigate(Xp.COMPUTER) } },
          { text: "My Documents", action: function() { win.navigate(app.dirs.documents) } }
        ] },
        { text: "Refresh", shortcut: "F5", action: win.refresh }
      ])
    }
    if (title === "Favorites") {
      var fav = [{ text: "Add to Favorites...", enabled: win.isFolder, action: function() { app.addFavorite(win.location) } },
                 { separator: true }]
      if (app.favorites.length === 0) fav.push({ text: "(Empty)", enabled: false })
      for (var i = 0; i < app.favorites.length; i++) {
        (function(f) { fav.push({ text: f.name, icon: app.folderIcon(f.path), action: function() { win.navigate(f.path) } }) })(app.favorites[i])
      }
      return fav
    }
    if (title === "Tools") {
      return [
        { text: "Show Hidden Files and Folders", checked: !!app.settings.showHidden, action: function() { app.setSetting("showHidden", !app.settings.showHidden) } },
        { text: "Hide Extensions for Known File Types", checked: !!app.settings.hideExtensions, action: function() { app.setSetting("hideExtensions", !app.settings.hideExtensions) } },
        { separator: true },
        { text: "Open Command Prompt Here", enabled: win.isFolder, action: win.openTerminal }
      ]
    }
    if (title === "Help") {
      return [
        { text: "Help and Support Center", action: function() { app.detach(["omarchy-launch-manual"]) } },
        { separator: true },
        { text: "About Explorer", action: function() {
            win.message({ title: "About Explorer", icon: "info",
                          text: "Luna XP Explorer\nA file manager in the style of Windows XP, for Omarchy.\n\nNot affiliated with Microsoft." }) } }
      ]
    }
    return []
  }

  function itemMenu(openWith) {
    var sel = win.selectedPaths()
    if (win.isComputer) {
      var item = win.computerItem(sel[0])
      var mounted = item && (!item.drive || item.drive.mount !== "")
      var m = [{ text: mounted ? "Open" : "Mount", bold: true, action: function() { win.openComputerItem(item) } },
               { text: "Explore", enabled: !!mounted, action: function() { app.openWindow(item.path, "") } }]
      if (item && item.drive && item.drive.mount !== "" && item.drive.mount !== "/" && (item.drive.removable || item.drive.optical)) {
        m.push({ separator: true }, { text: item.drive.optical ? "Eject" : "Safely Remove", action: function() {
          app.run(["udisksctl", "unmount", "-b", item.drive.device], function(code, out, err) {
            app.refreshDrives()
            if (code !== 0) win.message({ title: item.name, icon: "error", text: "The device cannot be stopped right now.\n\n" + String(err).trim() })
          })
        } })
      }
      m.push({ separator: true }, { text: "Properties", action: win.showProperties })
      return m
    }
    if (win.isTrash) {
      return [{ text: "Restore", bold: true, action: function() { win.restore(win.selectedPaths()) } },
              { separator: true },
              { text: "Delete", action: function() { win.deleteSelection(true) } },
              { separator: true },
              { text: "Properties", action: win.showProperties }]
    }
    var single = sel.length === 1
    var row = single ? win.rowForPath(sel[0]) : null
    var items = [{ text: "Open", bold: true, action: win.openSelection }]
    if (row && row.isDir) items.push({ text: "Explore", action: function() { app.openWindow(row.path, "") } })
    if (row && !row.isDir && openWith && openWith.length > 0) {
      items.push({ text: "Open With", items: openWith.map(function(a) {
        return { text: a.name, icon: a.icon, bold: a.isDefault, action: function() { app.detach(["gio", "launch", a.file, row.path]) } }
      }) })
    }
    if (win.isSearch && row) items.push({ text: "Open Containing Folder", action: function() { win.navigate(Xp.parentOf(row.path), row.path) } })
    items.push({ separator: true },
               { text: "Cut", action: function() { win.copySelection(true) } },
               { text: "Copy", action: function() { win.copySelection(false) } },
               { separator: true },
               { text: "Delete", action: function() { win.deleteSelection(false) } },
               { text: "Rename", enabled: single, action: win.startRename },
               { separator: true },
               { text: "Properties", action: win.showProperties })
    return items
  }
  function backgroundMenu() {
    var items = [{ text: "View", items: win.viewItems() },
                 { text: "Arrange Icons By", items: win.arrangeItems() },
                 { text: "Refresh", action: win.refresh }]
    if (win.isTrash) {
      items.push({ separator: true }, { text: "Empty Recycle Bin", enabled: app.trashCount > 0, action: win.emptyTrash },
                 { text: "Restore All Items", enabled: folderModel.count > 0, action: win.restoreAll })
    }
    if (win.canWrite) {
      items.push({ separator: true },
                 { text: "Paste", enabled: win.canPaste, action: win.paste },
                 { separator: true },
                 { text: "New", items: [{ text: "Folder", action: win.newFolder }] })
    }
    items.push({ separator: true }, { text: "Properties", action: function() { win.clearSelection(); win.showProperties() } })
    return items
  }
  function contextMenuAt(x, y) {
    menubar.openTitle = ""
    if (win.selectionCount === 0) { menuLayer.open(win.backgroundMenu(), x, y); return }
    var sel = win.selectedPaths()
    var row = sel.length === 1 && (win.isFolder || win.isSearch) ? win.rowForPath(sel[0]) : null
    if (!row || row.isDir) { menuLayer.open(win.itemMenu(null), x, y); return }
    // A single file: find the programs that open its type first.
    app.run(["bash", "-c", win.openWithScript, "lunaxp", row.path], function(code, out) {
      var apps = []
      var seen = {}
      String(out).split("\n").forEach(function(line) {
        var f = line.split("\t")
        if (f[0] !== "app" || f.length < 4) return
        var id = f[1].replace(/^.*\//, "")
        if (seen[id]) return
        seen[id] = true
        var entry = DesktopEntries.byId(id.replace(/\.desktop$/, ""))
        apps.push({ file: f[1], name: f[2], isDefault: f[3] === "1",
                    icon: entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "" })
      })
      apps.sort(function(a, b) { return (b.isDefault - a.isDefault) || a.name.localeCompare(b.name) })
      menuLayer.open(win.itemMenu(apps), x, y)
    })
  }
  // Prints "app<TAB>desktop file<TAB>name<TAB>1 if default" for each program
  // whose desktop entry lists the file's MIME type.
  readonly property string openWithScript: '
f=$1
mime=$(xdg-mime query filetype "$f" 2>/dev/null)
[[ -n $mime ]] || exit 0
default=$(xdg-mime query default "$mime" 2>/dev/null)
for d in "${XDG_DATA_HOME:-$HOME/.local/share}/applications" /usr/local/share/applications /usr/share/applications; do
  [[ -d $d ]] || continue
  for file in "$d"/*.desktop; do
    [[ -f $file ]] || continue
    awk -v m="$mime" -F= \'/^\\[/{ inmain = ($0 == "[Desktop Entry]") } inmain && /^MimeType=/{ n = split($2, a, ";"); for (i = 1; i <= n; i++) if (a[i] == m) found = 1 } inmain && /^NoDisplay=true/{ hidden = 1 } inmain && /^Name=/ && !name { name = substr($0, 6) } END { if (found && !hidden) print name }\' "$file" | while IFS= read -r name; do
      printf "app\t%s\t%s\t%s\n" "$file" "$name" "$([[ ${file##*/} == "$default" ]] && echo 1 || echo 0)"
    done
  done
done'

  function openTerminal() {
    if (win.isFolder) app.detach(["omarchy-launch-terminal", "--dir=" + win.location])
  }

  function historyMenu(forward) {
    var list = forward ? win.forwardStack : win.backStack
    var items = []
    for (var i = list.length - 1, n = 1; i >= 0 && n <= 9; i--, n++) {
      (function(steps, loc) {
        items.push({ text: app.displayName(loc), action: function() { forward ? win.goForward(steps) : win.goBack(steps) } })
      })(n, list[i])
    }
    return items
  }
  function addressMenu() {
    var entries = [
      { loc: app.dirs.desktop, name: "Desktop", indent: 0, icon: app.tango("user-desktop") },
      { loc: app.dirs.documents, name: "My Documents", indent: 1 },
      { loc: app.home, name: app.userTitle, indent: 1, skip: app.dirs.desktop === app.home },
      { loc: Xp.COMPUTER, name: "My Computer", indent: 1 }
    ]
    for (var i = 0; i < app.drives.length; i++) {
      if (app.drives[i].mount !== "") entries.push({ loc: app.drives[i].mount, name: app.drives[i].name, indent: 2 })
    }
    entries.push({ loc: Xp.TRASH, name: "Recycle Bin", indent: 1 })
    entries = entries.filter(function(e) { return !e.skip })
    var known = entries.some(function(e) { return e.loc === win.location })
    if (!known && win.location !== "") entries.push({ loc: win.location, name: app.addressText(win.location), indent: 1 })
    return entries.map(function(e) {
      return { text: e.name, icon: e.icon || app.folderIcon(e.loc), indent: e.indent, current: e.loc === win.location,
               action: function() { win.navigate(e.loc) } }
    })
  }

  // ================================================================= dialogs
  property var messageSpec: null
  function message(spec) { win.messageSpec = spec }
  onMessageSpecChanged: if (messageSpec) menuLayer.close()
  onPropertiesInfoChanged: if (propertiesInfo) menuLayer.close()

  // ================================================================== tasks
  readonly property var taskGroups: {
    var v = win.selectionVersion
    var sel = win.selectedPaths()
    var groups = []
    var others = []
    function place(loc) {
      return { text: app.displayName(loc), icon: app.folderIcon(loc), action: function() { win.navigate(loc) } }
    }
    if (win.isComputer) {
      groups.push({ title: "System Tasks", links: [
        { text: "View system information", icon: app.tango("utilities-system-monitor"), action: function() { app.detach(["omarchy-launch-about"]) } },
        { text: "Add or remove programs", icon: app.tango("system-installer"), action: function() { app.detach(["omarchy-menu", "summon", "install"]) } },
        { text: "Change a setting", icon: app.tango("preferences-system"), action: function() { app.detach(["omarchy-menu", "summon", "setup"]) } }
      ] })
      others = [place(app.dirs.documents)]
      if (win.existing.publicShare) others.push(place(app.dirs.publicShare))
      others.push({ text: "Control Panel", icon: app.tango("preferences-desktop"), action: function() { app.detach(["omarchy-menu", "summon", "setup"]) } })
    } else if (win.isTrash) {
      groups.push({ title: "Recycle Bin Tasks", links: [
        { text: "Empty the Recycle Bin", icon: app.tango("user-trash"), enabled: folderModel.count > 0, action: win.emptyTrash },
        sel.length > 0 ? { text: sel.length === 1 ? "Restore this item" : "Restore the selected items", icon: app.tango("edit-undo"),
                           action: function() { win.restore(win.selectedPaths()) } }
                       : { text: "Restore all items", icon: app.tango("edit-undo"), enabled: folderModel.count > 0, action: win.restoreAll }
      ] })
      others = [place(app.dirs.desktop), place(app.dirs.documents), place(Xp.COMPUTER)]
    } else if (win.isFolder || win.isSearch) {
      var links = []
      var row = sel.length === 1 ? win.rowForPath(sel[0]) : null
      var noun = row ? (row.isDir ? "folder" : "file") : ""
      if (sel.length === 0 && win.isFolder) {
        links.push({ text: "Make a new folder", icon: app.tango("folder-new"), action: win.newFolder })
        links.push({ text: "Open a command prompt here", icon: app.tango("utilities-terminal"), action: win.openTerminal })
      } else if (sel.length > 0) {
        if (row) links.push({ text: "Rename this " + noun, icon: app.tango("accessories-text-editor"), action: win.startRename })
        links.push({ text: row ? "Move this " + noun : "Move the selected items", icon: app.tango("go-jump"), action: function() { win.chooseFolderAndTransfer("move") } })
        links.push({ text: row ? "Copy this " + noun : "Copy the selected items", icon: app.tango("edit-copy"), action: function() { win.chooseFolderAndTransfer("copy") } })
        links.push({ text: row ? "Delete this " + noun : "Delete the selected items", icon: app.tango("edit-delete"), action: function() { win.deleteSelection(false) } })
      }
      if (links.length > 0) groups.push({ title: "File and Folder Tasks", links: links })
      if (win.isFolder) {
        var parent = Xp.parentOf(win.location)
        if (parent !== "") others.push(place(parent))
      }
      if (win.location !== app.dirs.documents) others.push(place(app.dirs.documents))
      if (win.existing.publicShare && win.location !== app.dirs.publicShare) others.push(place(app.dirs.publicShare))
      others.push(place(Xp.COMPUTER))
    }
    if (others.length > 0) groups.push({ title: "Other Places", links: others })
    groups.push({ title: "Details", details: win.detailsFor(sel) })
    return groups
  }

  function detailsFor(sel) {
    if (win.isComputer) {
      if (sel.length === 1) {
        var item = win.computerItem(sel[0])
        if (item && item.drive) {
          var d = item.drive
          var lines = [d.kind]
          if (d.free >= 0) lines.push("Free Space: " + Xp.sizeShort(d.free))
          if (d.size > 0) lines.push("Total Size: " + Xp.sizeShort(d.size))
          if (d.fstype !== "") lines.push("File System: " + d.fstype)
          if (d.mount === "") lines.push("Not mounted: double-click to open it.")
          return { title: d.name, lines: lines }
        }
        if (item) return { title: item.name, lines: ["File Folder"] }
      }
      return { title: "My Computer", lines: ["System Folder"] }
    }
    if (sel.length === 1) {
      var row = win.rowForPath(sel[0])
      if (row) {
        var out = [Xp.typeName(row.name, row.isDir)]
        if (win.isTrash) out.push("Original Location: " + Xp.parentOf(win.originFor(row.name)))
        out.push("Date Modified: " + Xp.formatLong(row.modified))
        if (!row.isDir) out.push("Size: " + Xp.sizeShort(Number(row.size)))
        return { title: win.displayNameFor(row.name, row.isDir), lines: out,
                 image: !row.isDir && Xp.isImage(row.name) ? win.fileUrl(row.path) : "" }
      }
    }
    if (sel.length > 1) {
      var total = 0
      var anyFolder = false
      for (var i = 0; i < sel.length; i++) {
        var r = win.rowForPath(sel[i])
        if (r && !r.isDir) total += Number(r.size)
        else anyFolder = true
      }
      return { title: sel.length + " items selected.", lines: anyFolder ? [] : ["Total File Size: " + Xp.sizeShort(total)] }
    }
    if (win.isTrash) return { title: "Recycle Bin", lines: ["System Folder"] }
    if (win.isSearch) return { title: "Search Results", lines: [win.searchFound + " items found"] }
    return { title: app.displayName(win.location), lines: ["File Folder"] }
  }

  // ============================================================== keyboard
  property string typeBuffer: ""
  Timer { id: typeReset; interval: 1000; onTriggered: win.typeBuffer = "" }

  function handleKey(event) {
    var ctrl = event.modifiers & Qt.ControlModifier
    var shift = event.modifiers & Qt.ShiftModifier
    var alt = event.modifiers & Qt.AltModifier
    var k = event.key
    if (win.renamingPath !== "") return
    if (k === Qt.Key_Return || k === Qt.Key_Enter) {
      if (alt) win.showProperties(); else win.openSelection()
    }
    else if (k === Qt.Key_Backspace) win.goUp()
    else if (k === Qt.Key_Delete) win.deleteSelection(shift)
    else if (k === Qt.Key_F2) win.startRename()
    else if (ctrl && k === Qt.Key_A) win.selectAll()
    else if (ctrl && k === Qt.Key_C) win.copySelection(false)
    else if (ctrl && k === Qt.Key_X) win.copySelection(true)
    else if (ctrl && k === Qt.Key_V) win.paste()
    else if (k === Qt.Key_Menu || (shift && k === Qt.Key_F10)) {
      var r = content.view ? content.view.mapToItem(root, 40, 40) : Qt.point(root.width / 2, root.height / 2)
      win.contextMenuAt(r.x, r.y)
    }
    else if (k === Qt.Key_Up || k === Qt.Key_Down || k === Qt.Key_Left || k === Qt.Key_Right ||
             k === Qt.Key_Home || k === Qt.Key_End || k === Qt.Key_PageUp || k === Qt.Key_PageDown) {
      if (alt || win.isComputer || !content.view) { event.accepted = false; return }
      var to = content.view.neighbor(win.currentIndex, k)
      if (to < 0) return
      if (shift && win.anchorIndex >= 0) {
        var a = Math.min(win.anchorIndex, to), b = Math.max(win.anchorIndex, to)
        var range = []
        for (var i = a; i <= b; i++) range.push(win.pathAt(i))
        win.setSelection(range)
      } else if (!ctrl) {
        win.selectOnly(win.pathAt(to))
        win.anchorIndex = to
      }
      win.currentIndex = to
      content.view.positionAt(to)
    }
    else if (!ctrl && !alt && event.text.length === 1 && event.text >= " " && event.text !== "\u007f") {
      // Type-ahead: jump to the first name starting with what was typed.
      win.typeBuffer += event.text.toLowerCase()
      typeReset.restart()
      var n = win.itemCount()
      var start = win.typeBuffer.length === 1 ? win.currentIndex + 1 : Math.max(0, win.currentIndex)
      for (var j = 0; j < n; j++) {
        var idx = (start + j) % n
        var name = win.isComputer ? (win.computerItems[idx] ? win.computerItems[idx].name : "") : (win.rowAt(idx) ? win.rowAt(idx).name : "")
        if (String(name).toLowerCase().indexOf(win.typeBuffer) === 0) {
          win.selectOnly(win.pathAt(idx))
          win.currentIndex = idx
          win.anchorIndex = idx
          if (content.view && !win.isComputer) content.view.positionAt(idx)
          break
        }
      }
    }
    else { event.accepted = false; return }
    event.accepted = true
  }

  Shortcut { sequences: ["F5", "Ctrl+R"]; onActivated: win.refresh() }
  Shortcut { sequence: "Alt+Left"; onActivated: win.goBack(1) }
  Shortcut { sequence: "Alt+Right"; onActivated: win.goForward(1) }
  Shortcut { sequence: "Alt+Up"; onActivated: win.goUp() }
  Shortcut { sequences: ["Ctrl+E", "Ctrl+F", "F3"]; onActivated: win.toggleBar("search") }
  Shortcut { sequences: ["Alt+D", "Ctrl+L", "F6"]; onActivated: address.focusField() }
  Shortcut { sequence: "F4"; onActivated: win.openAddressMenu() }
  Shortcut { sequence: "Ctrl+N"; onActivated: app.openWindow(win.location, "") }
  Shortcut { sequence: "Ctrl+W"; onActivated: win.closeWindow() }
  Shortcut { sequence: "Ctrl+Shift+N"; onActivated: win.newFolder() }

  function openAddressMenu() {
    var p = address.mapToItem(root, 0, 0)
    menubar.openTitle = ""
    menuLayer.open(win.addressMenu(), p.x + 50, p.y + address.height)
  }

  // ================================================================= start
  Component.onCompleted: {
    win.probeComputerFolders()
    if (win.initialSelect !== "") win.navigate(Xp.parentOf(win.initialSelect), win.initialSelect)
    else win.navigate(win.initialPath)
  }

  // ================================================================ layout
  Item {
    id: root
    anchors.fill: parent

    MenuBar {
      id: menubar
      width: parent.width
      onTitleActivated: function(title, x, y) {
        if (menuLayer.isOpen && menubar.openTitle === title) { menuLayer.close(); return }
        menubar.openTitle = title
        menuLayer.open(win.menuFor(title), x, y)
      }
    }
    Rectangle { y: 22; width: parent.width; height: 1; color: Xp.bandRuleDark }
    Rectangle { y: 23; width: parent.width; height: 1; color: Xp.bandRuleLight }

    // Toolbar.
    Rectangle {
      id: toolbar
      y: 24
      width: parent.width
      height: 38
      gradient: Gradient {
        GradientStop { position: 0.0; color: Xp.bandToolTop }
        GradientStop { position: 1.0; color: Xp.bandToolBottom }
      }
      component Separator: Item {
        width: 8
        height: 32
        Rectangle { x: 3; y: 1; width: 1; height: 30; color: Xp.toolSeparatorDark }
        Rectangle { x: 4; y: 1; width: 1; height: 30; color: Xp.toolSeparatorLight }
      }
      Row {
        x: 0
        y: 3
        spacing: 1
        ToolButton {
          id: backButton
          icon: "assets/nav-back.svg"
          disabledIcon: "assets/nav-back-disabled.svg"
          text: "Back"
          dropdown: true
          enabledState: win.backStack.length > 0
          onClicked: win.goBack(1)
          onDropdownClicked: { menubar.openTitle = ""; var p = backButton.mapToItem(root, 0, backButton.height); menuLayer.open(win.historyMenu(false), p.x, p.y) }
        }
        ToolButton {
          id: forwardButton
          icon: "assets/nav-forward.svg"
          disabledIcon: "assets/nav-forward-disabled.svg"
          dropdown: true
          enabledState: win.forwardStack.length > 0
          onClicked: win.goForward(1)
          onDropdownClicked: { menubar.openTitle = ""; var p = forwardButton.mapToItem(root, 0, forwardButton.height); menuLayer.open(win.historyMenu(true), p.x, p.y) }
        }
        ToolButton {
          icon: "assets/folder-up.png"
          enabledState: win.canGoUp
          onClicked: win.goUp()
        }
        Separator {}
        ToolButton {
          icon: "assets/tango/system-search.svg"
          text: "Search"
          checked: win.explorerBar === "search"
          onClicked: win.toggleBar("search")
        }
        ToolButton {
          icon: "assets/folder.png"
          text: "Folders"
          checked: win.explorerBar === "folders"
          onClicked: win.toggleBar("folders")
        }
        Separator {}
        ToolButton {
          id: viewsButton
          icon: "assets/views.svg"
          dropdown: true
          dropdownOnly: true
          onDropdownClicked: { menubar.openTitle = ""; var p = viewsButton.mapToItem(root, 0, viewsButton.height); menuLayer.open(win.viewItems(), p.x, p.y) }
        }
      }
    }
    Rectangle { y: 62; width: parent.width; height: 1; color: Xp.bandRuleDark }
    Rectangle { y: 63; width: parent.width; height: 1; color: Xp.bandRuleLight }

    AddressBar {
      id: address
      y: 64
      width: parent.width
      address: app.addressText(win.location)
      icon: app.folderIcon(win.location)
      onSubmitted: function(text) { win.navigateText(text); if (content.view) content.view.forceActiveFocus() }
      onDropdownRequested: function(x, y, width) { menubar.openTitle = ""; var p = address.mapToItem(root, x, y); menuLayer.open(win.addressMenu(), p.x, p.y) }
    }

    // Body: the task pane or an Explorer bar, then the files.
    Item {
      id: body
      y: 86
      width: parent.width
      height: parent.height - y - (status.visible ? status.height : 0)

      TaskPane {
        id: taskPane
        visible: win.explorerBar === ""
        width: 209
        height: parent.height
        groups: win.taskGroups
      }
      Loader {
        id: folderPaneLoader
        active: win.explorerBar === "folders"
        visible: active
        width: 220
        height: parent.height
        sourceComponent: FolderTree { explorer: win; app: win.app; onCloseRequested: win.explorerBar = "" }
      }
      Loader {
        id: searchPaneLoader
        active: win.explorerBar === "search"
        visible: active
        width: 220
        height: parent.height
        sourceComponent: SearchPane { explorer: win; onCloseRequested: win.explorerBar = "" }
      }
      Rectangle {
        visible: win.explorerBar !== ""
        x: 220
        width: 4
        height: parent.height
        color: Xp.face
        Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: "#ACA899" }
      }

      FocusScope {
        id: content
        x: win.explorerBar === "" ? 209 : 224
        width: parent.width - x
        height: parent.height
        focus: true
        readonly property Item view: win.isComputer ? computerView : folderView

        FolderView {
          id: folderView
          anchors.fill: parent
          visible: !win.isComputer
          focus: !win.isComputer
          explorer: win
          model: win.model
          mode: win.viewMode
        }
        ComputerView {
          id: computerView
          anchors.fill: parent
          visible: win.isComputer
          focus: win.isComputer
          explorer: win
          sections: win.computerSections
          mode: win.viewMode
        }
        Keys.onPressed: function(event) { win.handleKey(event) }
      }
    }

    StatusBar {
      id: status
      anchors.bottom: parent.bottom
      width: parent.width
      visible: !!app.settings.statusBar
      zoneIcon: app.tango("computer")
      text: {
        var v = win.selectionVersion
        if (win.selectionCount > 0) return win.selectionCount + " object" + (win.selectionCount === 1 ? "" : "s") + " selected"
        var n = win.itemCount()
        return n + " object" + (n === 1 ? "" : "s")
      }
      size: {
        var v = win.selectionVersion
        var c = folderModel.count
        if (win.isComputer) return ""
        var total = 0
        var sel = win.selectedPaths()
        var any = false
        if (sel.length > 0) {
          for (var i = 0; i < sel.length; i++) { var r = win.rowForPath(sel[i]); if (r && !r.isDir) { total += Number(r.size); any = true } }
        } else {
          for (var j = 0; j < win.itemCount(); j++) { var row = win.rowAt(j); if (row && !row.isDir) { total += Number(row.size); any = true } }
        }
        return any ? Xp.sizeShort(total) : ""
      }
    }

    // Back and forward mouse buttons.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.BackButton | Qt.ForwardButton
      z: 900
      onPressed: function(mouse) {
        if (mouse.button === Qt.BackButton) win.goBack(1)
        else win.goForward(1)
      }
    }

    MenuLayer {
      id: menuLayer
      anchors.fill: parent
      menubarHook: function(x, y, pressed) {
        if (menubar.openTitle === "") return false
        var hit = menubar.titleAt(x, y)
        if (!hit) return false
        if (pressed && hit.title === menubar.openTitle) { menuLayer.close(); return true }
        if (hit.title !== menubar.openTitle) {
          menubar.openTitle = hit.title
          menuLayer.open(win.menuFor(hit.title), hit.x, menubar.height)
        }
        return true
      }
      onClosed: {
        menubar.openTitle = ""
        if (content.view) content.view.forceActiveFocus()
      }
    }

    Loader {
      anchors.fill: parent
      active: win.messageSpec !== null
      z: 2100
      sourceComponent: MessageBox {
        spec: win.messageSpec
        onFinished: function(result) {
          var cb = win.messageSpec ? win.messageSpec.onResult : null
          win.messageSpec = null
          if (content.view) content.view.forceActiveFocus()
          if (typeof cb === "function") cb(result)
        }
      }
    }
    Loader {
      anchors.fill: parent
      active: win.propertiesInfo !== null
      z: 2050
      sourceComponent: PropertiesDialog {
        info: win.propertiesInfo || {}
        onFinished: { win.propertiesInfo = null; if (content.view) content.view.forceActiveFocus() }
      }
    }
    ProgressDialog {
      id: progress
      property bool shown: false
      visible: shown
      z: 2040
      onCancel: if (win.transferRunner) win.transferRunner.running = false
    }
  }
}
