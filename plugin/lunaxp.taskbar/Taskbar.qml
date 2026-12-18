import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons
import "Luna.js" as Luna
import "Apps.js" as Apps

// The Luna taskbar: a full bar option for omarchy-shell (kind "bar").
//
// The host injects omarchyPath, shell, manifest, barConfig, barWidgetRegistry
// and pluginRegistry, and reads position, barSize, barHidden, fontFamily and
// screenBarSizes back so notifications and popups clear the taskbar. The
// functions below the properties are the rest of the bar contract; this bar
// hosts no Omarchy widgets, so the widget-panel ones answer "none".
Item {
  id: root

  // ----------------------------------------------------------- host contract
  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null
  property var barConfig: ({})
  property var barWidgetRegistry: null
  property var pluginRegistry: null

  readonly property bool replacementHost: true
  readonly property string position: "bottom"
  readonly property bool vertical: false
  readonly property int barSize: Luna.taskbarHeight
  readonly property string fontFamily: Luna.fontUi
  property bool barHidden: false
  property var activePopout: null
  readonly property bool sessionLocked: !!(root.shell && root.shell.sessionLocked)

  readonly property var screenBarSizes: {
    var sizes = ({})
    var screens = Quickshell.screens
    for (var i = 0; i < screens.length; i++) sizes[screens[i].name] = root.barHidden ? 0 : root.barSize
    return sizes
  }

  function barSizeFor(screenName) { return root.barHidden ? 0 : root.barSize }
  function drawn() { return panels.instances.length > 0 }
  function summonBarWidget(pluginId) { return false }
  function hideBarWidget(pluginId) { return false }
  function isBarWidgetOpen(pluginId) { return false }
  function panelWidgetIdAt(region, index) { return "" }
  function widgetSpans() { return "" }
  function cycleBackground() {}
  function mistDepthFor(screen) { return 0 }
  function debugBarGeometry() { return "" }
  function requestPopout(key) { root.activePopout = key }
  function releasePopout(key) { if (root.activePopout === key) root.activePopout = null }

  // ------------------------------------------------------------------ paths
  readonly property string home: Quickshell.env("HOME")
  readonly property string stateDir: home + "/.local/state/lunaxp"
  readonly property string configDir: home + "/.config/omarchy/luna-xp"
  readonly property string userName: {
    var name = Quickshell.env("USER") || "User"
    return name.charAt(0).toUpperCase() + name.slice(1)
  }

  // --------------------------------------------------------------- bar-off
  // Super + Shift + Space hides the bar by creating this flag.
  Process {
    id: barHiddenProbe
    running: true
    command: ["bash", "-c", "[[ -f $HOME/.local/state/omarchy/toggles/bar-off ]] && echo yes || echo no"]
    stdout: SplitParser { onRead: function(line) { root.barHidden = String(line).trim() === "yes" } }
  }
  FileView {
    path: root.home + "/.local/state/omarchy/toggles"
    watchChanges: true
    printErrors: false
    onFileChanged: barHiddenProbe.running = true
  }

  // ------------------------------------------------------------- open state
  property bool startOpen: false
  property var startScreen: null
  property string dialog: ""          // "", "turnoff", "logoff", "run"
  property var dialogScreen: null
  property var volumeScreen: null
  property real volumeAnchorX: 0
  property var windowMenu: null        // { task, screen, x }

  function focusedScreen() {
    var monitor = Hyprland.focusedMonitor
    var screens = Quickshell.screens
    if (monitor) {
      for (var i = 0; i < screens.length; i++) if (screens[i].name === monitor.name) return screens[i]
    }
    return screens.length > 0 ? screens[0] : null
  }

  function toggleStart(screen) {
    if (root.startOpen) { root.closeStart(); return }
    root.closeTransient()
    root.startScreen = screen || root.focusedScreen()
    root.refreshDefaults()
    root.startOpen = true
  }

  function closeStart() { root.startOpen = false }

  function closeTransient() {
    root.volumeScreen = null
    root.windowMenu = null
  }

  function openDialog(name, screen) {
    root.closeStart()
    root.closeTransient()
    root.dialogScreen = screen || root.startScreen || root.focusedScreen()
    root.dialog = name
  }

  function closeDialog() { root.dialog = "" }

  // --------------------------------------------------------------- running
  function exec(argv) {
    Quickshell.execDetached(argv)
  }

  // Opens a folder in the default file manager. explorerPath is where the
  // Luna XP Explorer goes instead when it is that default (computer:///).
  function openPath(path, explorerPath) {
    root.exec(["bash", "-c",
      'if command -v omarchy-luna-xp-explorer >/dev/null && [[ $(xdg-mime query default inode/directory 2>/dev/null) == lunaxp-explorer.desktop ]]; then exec omarchy-luna-xp-explorer "$2"; else exec xdg-open "$1"; fi',
      "luna-open", String(path), String(explorerPath || path)])
  }

  function runCommand(text) {
    var command = String(text || "").trim()
    if (command.length === 0) return
    root.exec(["bash", "-c", "omarchy_run=$1; if [[ $omarchy_run =~ ^[a-zA-Z][a-zA-Z0-9+.-]*:// || -e ${omarchy_run/#\\~/$HOME} ]]; then exec xdg-open \"${omarchy_run/#\\~/$HOME}\"; else exec uwsm-app -- bash -c \"$omarchy_run\"; fi", "luna-run", command])
  }

  // ---------------------------------------------------------- applications
  readonly property var entries: {
    var list = []
    var values = DesktopEntries.applications.values
    for (var i = 0; i < values.length; i++) {
      var entry = values[i]
      if (!entry || entry.noDisplay) continue
      list.push(entry)
    }
    return list
  }

  readonly property var entryIds: {
    var ids = ({})
    for (var i = 0; i < root.entries.length; i++) ids[root.entries[i].id] = true
    return ids
  }

  function entryById(id) {
    var key = String(id || "").replace(/\.desktop$/, "")
    return key ? DesktopEntries.byId(key) : null
  }

  function terminalCommand(entry) {
    if (!entry || !entry.runInTerminal) return []
    return (entry.command || []).filter(function(word) { return !/^%[a-zA-Z]$/.test(String(word)) })
  }

  function launch(entry) {
    if (!entry) return
    root.usage = Apps.recordLaunch(root.usage, entry.id, Date.now())
    usageFile.setText(JSON.stringify(root.usage))
    var command = root.terminalCommand(entry)
    if (command.length > 0) root.exec(["omarchy-launch-tui"].concat(command))
    else root.exec(["uwsm-app", "--", "gtk-launch", "--", entry.id + ".desktop"])
  }

  property var usage: ({})
  FileView {
    id: usageFile
    path: root.stateDir + "/usage.json"
    printErrors: false
    atomicWrites: true
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        if (parsed && typeof parsed === "object") root.usage = parsed
      } catch (e) {}
    }
  }
  Component.onCompleted: root.exec(["mkdir", "-p", root.stateDir])

  // Pinned Internet and E-mail entries follow the default browser and mailer.
  property string browserId: ""
  property string mailId: ""
  function refreshDefaults() { defaultsProbe.running = true }
  Process {
    id: defaultsProbe
    running: true
    command: ["bash", "-c", "printf 'browser\\t%s\\n' \"$(omarchy-cmd-default-browser 2>/dev/null)\"; printf 'mail\\t%s\\n' \"$(xdg-mime query default x-scheme-handler/mailto 2>/dev/null)\""]
    stdout: SplitParser {
      onRead: function(line) {
        var parts = String(line).split("\t")
        var id = String(parts[1] || "").replace(/\.desktop$/, "").trim()
        if (parts[0] === "browser") root.browserId = id
        else if (parts[0] === "mail") root.mailId = id
      }
    }
  }

  // Optional ~/.config/omarchy/luna-xp/start-menu.json:
  //   { "pinned": ["brave-browser", "HEY"], "hidden": ["some-app"] }
  property var menuConfig: ({})
  FileView {
    path: root.configDir + "/start-menu.json"
    watchChanges: true
    printErrors: false
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        root.menuConfig = parsed && typeof parsed === "object" ? parsed : ({})
      } catch (e) { root.menuConfig = ({}) }
    }
    onFileChanged: reload()
    onLoadFailed: root.menuConfig = ({})
  }

  readonly property var hiddenIds: Array.isArray(root.menuConfig.hidden) ? root.menuConfig.hidden : []

  readonly property var visibleEntries: root.entries.filter(function(entry) {
    return root.hiddenIds.indexOf(entry.id) === -1
  })

  // [{ entry, title, subtitle }] for the top of the left column.
  readonly property var pinned: {
    var list = []
    if (Array.isArray(root.menuConfig.pinned)) {
      for (var i = 0; i < root.menuConfig.pinned.length; i++) {
        var custom = root.entryById(root.menuConfig.pinned[i])
        if (custom) list.push({ entry: custom, title: custom.name, subtitle: "" })
      }
      return list
    }
    var browser = root.entryById(root.browserId)
    if (browser) list.push({ entry: browser, title: "Internet", subtitle: browser.name })
    var mail = root.entryById(root.mailId)
    if (mail) list.push({ entry: mail, title: "E-mail", subtitle: mail.name })
    return list
  }

  readonly property var frequent: {
    var exclude = root.pinned.map(function(item) { return item.entry.id }).concat(root.hiddenIds)
    var available = ({})
    for (var i = 0; i < root.visibleEntries.length; i++) available[root.visibleEntries[i].id] = true
    var ids = Apps.mostUsed(root.usage, available, exclude, 6)
    var fill = root.visibleEntries.slice().sort(Apps.byName)
    for (var f = 0; f < fill.length && ids.length < 6; f++) {
      if (ids.indexOf(fill[f].id) === -1 && exclude.indexOf(fill[f].id) === -1) ids.push(fill[f].id)
    }
    return ids.map(function(id) { return root.entryById(id) }).filter(function(entry) { return !!entry })
  }

  readonly property var programs: Apps.programTree(root.visibleEntries)

  // My Recent Documents.
  property var recent: []
  FileView {
    path: root.home + "/.local/share/recently-used.xbel"
    watchChanges: true
    printErrors: false
    onLoaded: root.recent = Apps.recentFiles(text(), 15)
    onFileChanged: reload()
  }

  // --------------------------------------------------------------- windows
  // A window's entry: the desktop entry claiming its app id, its
  // StartupWMClass, or (web apps) the entry whose StartupWMClass it carries.
  function entryForAppId(appId) {
    var id = String(appId || "")
    if (!id) return null
    var entry = DesktopEntries.heuristicLookup(id)
    if (entry) return entry
    var lower = id.toLowerCase()
    var values = DesktopEntries.applications.values
    for (var i = 0; i < values.length; i++) {
      if (String(values[i].startupClass || "").toLowerCase() === lower) return values[i]
    }
    return null
  }

  function iconNamesFor(appId) {
    var entry = root.entryForAppId(appId)
    var names = []
    if (entry && entry.icon) names.push(entry.icon)
    if (appId) {
      names.push(appId)
      names.push(String(appId).toLowerCase())
    }
    return names
  }

  readonly property var tasks: {
    var list = []
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var t = toplevels[i]
      var workspace = t.workspace
      var wsName = workspace ? String(workspace.name || "") : ""
      var minimized = wsName === "special:minimized"
      if (wsName.indexOf("special:") === 0 && !minimized) continue
      var wayland = t.wayland
      if (wayland && wayland.parent && !minimized) continue
      var appId = wayland ? String(wayland.appId || "") : ""
      list.push({
        toplevel: t,
        address: root.normalizedAddress(t.address),
        title: String(t.title || (wayland ? wayland.title : "") || appId),
        appId: appId,
        workspaceId: workspace ? workspace.id : -1,
        minimized: minimized,
        active: !minimized && Hyprland.activeToplevel === t
      })
    }
    return list
  }

  function normalizedAddress(address) {
    var value = String(address || "").trim()
    if (value && value.indexOf("0x") !== 0) value = "0x" + value
    return /^0x[0-9a-f]+$/i.test(value) ? value : ""
  }

  function dispatch(command) {
    Hyprland.dispatch(command)
  }

  function currentWorkspaceId() {
    var monitor = Hyprland.focusedMonitor
    return monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
  }

  function activateTask(task) {
    if (!task) return
    if (task.minimized) { root.restoreTask(task); return }
    if (task.active) { root.minimizeTask(task); return }
    if (!task.address) { if (task.toplevel.wayland) task.toplevel.wayland.activate(); return }
    var target = "window = \"address:" + task.address + "\""
    root.dispatch("hl.dsp.focus({ " + target + " })")
    root.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
  }

  // Minimized windows wait on special:minimized, tagged with the workspace
  // they came from, the same way Omarchy's dock minimizes them.
  function minimizeTask(task) {
    if (!task || !task.address || task.minimized || !(task.workspaceId >= 1)) return
    var target = "window = \"address:" + task.address + "\""
    var tags = task.toplevel.lastIpcObject && task.toplevel.lastIpcObject.tags ? task.toplevel.lastIpcObject.tags : []
    for (var i = 0; i < tags.length; i++) {
      if (/^omarchy-minimized-from-[0-9]+$/.test(String(tags[i])))
        root.dispatch("hl.dsp.window.tag({ tag = \"-" + tags[i] + "\", " + target + " })")
    }
    root.dispatch("hl.dsp.window.tag({ tag = \"+omarchy-minimized-from-" + task.workspaceId + "\", " + target + " })")
    root.dispatch("hl.dsp.window.move({ workspace = \"special:minimized\", follow = false, " + target + " })")
    root.dispatch("hl.dsp.focus({ workspace = \"" + task.workspaceId + "\" })")
  }

  function restoreTask(task) {
    if (!task || !task.address) return
    var workspace = root.currentWorkspaceId()
    if (!(workspace >= 1)) return
    var target = "window = \"address:" + task.address + "\""
    root.dispatch("hl.dsp.window.move({ workspace = \"" + workspace + "\", " + target + " })")
    root.dispatch("hl.dsp.focus({ " + target + " })")
    root.dispatch("hl.dsp.window.alter_zorder({ mode = \"top\", " + target + " })")
  }

  function maximizeTask(task) {
    if (!task || !task.address) return
    if (task.minimized) root.restoreTask(task)
    var target = "window = \"address:" + task.address + "\""
    root.dispatch("hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\", " + target + " })")
  }

  function closeTask(task) {
    if (!task) return
    if (task.toplevel.wayland) task.toplevel.wayland.close()
    else if (task.address) root.dispatch("hl.dsp.window.close({ window = \"address:" + task.address + "\" })")
  }

  // ---------------------------------------------------------- power actions
  function standBy() { root.closeDialog(); root.exec(["systemctl", "suspend"]) }
  function turnOff() { root.closeDialog(); root.exec(["omarchy-system", "shutdown"]) }
  function restart() { root.closeDialog(); root.exec(["omarchy-system", "reboot"]) }
  function logOff() { root.closeDialog(); root.exec(["omarchy-system", "logout"]) }
  function switchUser() { root.closeDialog(); root.exec(["omarchy-system-lock"]) }

  // ------------------------------------------------------------------- UI
  Variants {
    id: panels
    model: Quickshell.screens

    delegate: Component {
      TaskbarWindow {
        required property var modelData
        screen: modelData
        host: root
      }
    }
  }

  // The user picture: ~/.face when there is one.
  property string faceSource: Qt.resolvedUrl("assets/user.jpg")
  Process {
    running: true
    command: ["bash", "-c", "[[ -f $HOME/.face ]] && echo yes"]
    stdout: SplitParser { onRead: function(line) { if (String(line).trim() === "yes") root.faceSource = "file://" + root.home + "/.face" } }
  }

  property alias startMenuWindow: startMenuWindow

  StartMenu {
    id: startMenuWindow
    host: root
    screen: root.startScreen
    open: root.startOpen && !!root.startScreen && !root.sessionLocked
  }

  VolumePopup {
    host: root
    screen: root.volumeScreen
    open: !!root.volumeScreen && !root.sessionLocked
    anchorX: root.volumeAnchorX
  }

  WindowMenu {
    host: root
    info: root.windowMenu
    open: !!root.windowMenu && !root.sessionLocked
  }

  PowerDialog {
    host: root
    screen: root.dialogScreen
    mode: root.dialog === "logoff" ? "logoff" : "turnoff"
    open: (root.dialog === "turnoff" || root.dialog === "logoff") && !!root.dialogScreen && !root.sessionLocked
  }

  RunDialog {
    host: root
    screen: root.dialogScreen
    open: root.dialog === "run" && !!root.dialogScreen && !root.sessionLocked
  }

  onSessionLockedChanged: if (sessionLocked) { root.closeStart(); root.closeTransient(); root.closeDialog() }

  // omarchy-shell lunaxp.taskbar <start|run|turnOff|logOff>
  ShellIpc {
    target: "lunaxp.taskbar"

    function start(): void { root.toggleStart(null) }
    function run(): void { root.openDialog("run", root.focusedScreen()) }
    function turnOff(): void { root.openDialog("turnoff", root.focusedScreen()) }
    function logOff(): void { root.openDialog("logoff", root.focusedScreen()) }
  }
}
