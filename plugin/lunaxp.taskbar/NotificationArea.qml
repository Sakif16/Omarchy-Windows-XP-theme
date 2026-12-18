import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Networking
import "Luna.js" as Luna

// The notification area: tray icons of running apps, then volume, network
// and battery, then the clock.
Item {
  id: area

  property var host: null
  property var panelWindow: null
  signal showTip(string text, Item item)
  signal hideTip()

  implicitWidth: row.implicitWidth + 10 + clock.implicitWidth + 14
  width: implicitWidth

  Fill {
    anchors.fill: parent
    stopList: Luna.trayStops
  }
  Rectangle {
    width: 1
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    color: "#1042AF"
  }
  Rectangle {
    x: 1
    width: 1
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    color: "#18BBFF"
    opacity: 0.6
  }

  // ----------------------------------------------------------- state
  readonly property var sink: Pipewire.defaultAudioSink
  PwObjectTracker { objects: area.sink ? [area.sink] : [] }
  readonly property bool hasAudio: !!sink && !!sink.audio
  readonly property real volume: hasAudio ? sink.audio.volume : 0
  readonly property bool muted: hasAudio ? sink.audio.muted : true

  readonly property var battery: UPower.displayDevice
  readonly property bool hasBattery: !!battery && battery.isLaptopBattery
  readonly property int batteryPercent: hasBattery ? Math.round(battery.percentage * 100) : 0
  readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged)

  readonly property var netDevices: Networking.devices ? Networking.devices.values : []
  readonly property var netDevice: {
    for (var i = 0; i < netDevices.length; i++) if (netDevices[i].connected) return netDevices[i]
    return null
  }
  readonly property bool netWireless: !!netDevice && netDevice.type === DeviceType.Wifi
  readonly property string netName: {
    if (!netDevice) return ""
    var networks = netDevice.networks ? netDevice.networks.values : []
    for (var i = 0; i < networks.length; i++) if (networks[i].connected) return String(networks[i].name || "")
    return String(netDevice.name || "")
  }

  function volumeIcon() {
    if (muted || volume <= 0.001) return "audio-volume-muted"
    if (volume < 0.34) return "audio-volume-low"
    if (volume < 0.67) return "audio-volume-medium"
    return "audio-volume-high"
  }

  Row {
    id: row
    x: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 4

    Repeater {
      model: SystemTray.items

      delegate: TrayIcon {
        required property var modelData
        names: [modelData.icon]
        tip: String(modelData.tooltipTitle || modelData.title || modelData.id || "")
        onLeftClicked: modelData.activate()
        onMiddleClicked: modelData.secondaryActivate()
        onRightClicked: function(item, x, y) {
          if (!modelData.hasMenu || !area.panelWindow) return
          var point = item.mapToItem(null, x, y)
          modelData.display(area.panelWindow, point.x, point.y)
        }
        onTipRequested: function(text, item) { area.showTip(text, item) }
        onTipDismissed: area.hideTip()
      }
    }

    TrayIcon {
      visible: area.hasAudio
      local: true
      names: [area.volumeIcon()]
      tip: area.muted ? "Volume: muted" : "Volume: " + Math.round(area.volume * 100) + "%"
      onLeftClicked: {
        var point = mapToItem(null, width / 2, 0)
        if (area.host.volumeScreen === area.panelWindow.screen) area.host.volumeScreen = null
        else {
          area.host.closeStart()
          area.host.windowMenu = null
          area.host.volumeAnchorX = point.x
          area.host.volumeScreen = area.panelWindow.screen
        }
      }
      onMiddleClicked: if (area.hasAudio) area.sink.audio.muted = !area.sink.audio.muted
      onWheeled: function(delta) {
        if (!area.hasAudio) return
        area.sink.audio.volume = Math.max(0, Math.min(1, area.sink.audio.volume + (delta > 0 ? 0.05 : -0.05)))
      }
      onTipRequested: function(text, item) { area.showTip(text, item) }
      onTipDismissed: area.hideTip()
    }

    TrayIcon {
      visible: area.netDevices.length > 0
      local: true
      names: [area.netDevice ? "network-idle" : "network-offline"]
      tip: area.netDevice
        ? (area.netWireless ? "Wireless Network Connection" : "Local Area Connection") + "\n" + area.netName + "\nConnected"
        : "Network cable unplugged or no wireless network"
      onLeftClicked: area.host.exec(["omarchy-menu", "summon", "setup.network"])
      onTipRequested: function(text, item) { area.showTip(text, item) }
      onTipDismissed: area.hideTip()
    }

    TrayIcon {
      visible: area.hasBattery
      local: true
      names: [area.batteryPercent <= 15 && !area.charging ? "battery-caution" : "battery"]
      tip: area.charging
        ? area.batteryPercent + "% remaining (charging)"
        : area.batteryPercent + "% remaining"
      onLeftClicked: area.host.exec(["omarchy-menu", "summon", "system"])
      onTipRequested: function(text, item) { area.showTip(text, item) }
      onTipDismissed: area.hideTip()
    }
  }

  // The clock: h:mm AM/PM; hovering shows the long date.
  LunaText {
    id: clock
    anchors.right: parent.right
    anchors.rightMargin: 14
    anchors.verticalCenter: parent.verticalCenter
    color: "#FFFFFF"
    text: Qt.locale("en_US").toString(clockSource.date, "h:mm AP")
    elide: Text.ElideNone

    SystemClock {
      id: clockSource
      precision: SystemClock.Minutes
    }

    MouseArea {
      anchors.fill: parent
      anchors.margins: -4
      hoverEnabled: true
      onEntered: tipTimer.restart()
      onExited: { tipTimer.stop(); area.hideTip() }
      onDoubleClicked: area.host.exec(["omarchy-menu", "summon", "setup"])
      Timer {
        id: tipTimer
        interval: 600
        onTriggered: area.showTip(Qt.locale("en_US").toString(clockSource.date, "dddd, MMMM d, yyyy"), clock)
      }
    }
  }
}
