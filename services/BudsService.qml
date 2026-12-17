import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import "../components"

// Galaxy Buds state and control, through GalaxyBudsClient's D-Bus service
// (me.timschneeberger.GalaxyBudsClient). The app keeps the buds' own link;
// this only reads its device object and asks it to change things.
//
// The device object exists only while the app is connected to the buds, so
// "linked" (Bluetooth) and "ready" (the app has them) are separate: linked
// buds with no app start it minimised, and an app that hasn't picked them up
// is asked to connect.
QtObject {
  id: buds

  readonly property string service: "me.timschneeberger.GalaxyBudsClient"
  readonly property string devPath: "/me/timschneeberger/galaxybudsclient/device"
  readonly property string devIface: "me.timschneeberger.GalaxyBudsClient.Device"
  readonly property string appPath: "/me/timschneeberger/galaxybudsclient"
  readonly property string appIface: "me.timschneeberger.GalaxyBudsClient.Application"

  // Off, or without the app, nothing here runs.
  property bool enabled: true
  property bool installed: false
  property var _probe: Process {
    running: buds.enabled
    command: ["sh", "-c", "command -v galaxybudsclient"]
    onExited: code => buds.installed = code === 0
  }

  // ---- Bluetooth: any connected device whose name says "Buds".
  property var btDevice: null
  readonly property bool linked: enabled && installed && !!btDevice && btDevice.connected
  function scan() {
    var list = Bluetooth.devices ? Bluetooth.devices.values : []
    var found = null
    for (var i = 0; i < list.length; i++) {
      var d = list[i]
      if (d && d.connected && /buds/i.test(String(d.name || d.deviceName || ""))) { found = d; break }
    }
    btDevice = found
  }

  // ---- What the app reports.
  property bool ready: false            // device object present
  property string name: ""
  property string model: ""
  property int batteryLeft: -1
  property int batteryRight: -1
  property int batteryCase: -1
  property string wearLeft: ""
  property string wearRight: ""
  property string mode: ""              // Off | AmbientSound | NoiseReduction | Adaptive
  property int ambient: -1
  property int ambientMax: -1
  property string pendingMode: ""       // shown at once, until the buds confirm
  property string error: ""
  property bool finding: false
  // GalaxyBudsClient 5.2.1 (the current release) can neither report nor set
  // the mode over D-Bus; it only has toggle actions. Then the mode shown is
  // the last one picked here, and the switch drives those toggles.
  property bool legacy: false
  property string localMode: ""
  property int localAmbient: -1

  // Preview with made-up values (omarchy-shell -q dynamicisland budsPreview on).
  property bool preview: false
  onPreviewChanged: if (preview) {
    name = "Galaxy Buds2 Pro (preview)"; model = "Buds2Pro"
    batteryLeft = 82; batteryRight = 76; batteryCase = 41
    wearLeft = "Wearing"; wearRight = "Wearing"
    mode = "NoiseReduction"; ambient = 1; ambientMax = 2
  }
  readonly property bool available: (linked && ready) || preview
  readonly property string shownMode: pendingMode || mode
  readonly property var modes: /Buds4/.test(model)
    ? ["Off", "AmbientSound", "NoiseReduction", "Adaptive"]
    : ["Off", "AmbientSound", "NoiseReduction"]
  readonly property string displayName: name || (btDevice ? String(btDevice.name || "") : "Galaxy Buds")
  readonly property int lowest: {
    var v = [batteryLeft, batteryRight].filter(function(x) { return x >= 0 })
    return v.length ? Math.min.apply(null, v) : -1
  }

  function modeLabel(m) {
    return m === "Off" ? I18n.tc("Kapalı|noise") : m === "AmbientSound" ? I18n.t("Ortam sesi") : m === "NoiseReduction" ? I18n.t("Gürültü engelleme")
      : m === "Adaptive" ? I18n.t("Uyarlanabilir") : "—"
  }

  // ---- Reading
  property var _read: Process {
    command: ["busctl", "--user", "--json=short", "call", buds.service, buds.devPath,
      "org.freedesktop.DBus.Properties", "GetAll", "s", buds.devIface]
    stdout: StdioCollector { id: readOut }
    stderr: StdioCollector { id: readErr }
    onExited: code => buds.parse(code === 0 ? readOut.text : "", readErr.text)
  }
  function refresh() { if (!_read.running) _read.running = true }

  function parse(text, err) {
    if (!text) {
      ready = false
      // No app: start it. (An app that hasn't got the buds yet is left to
      // connect on its own: its "Connect" action, sent over D-Bus, runs off
      // the UI thread and crashes GalaxyBudsClient.)
      if (linked && /ServiceUnknown|not activatable|was not provided/i.test(err)) startApp()
      return
    }
    var p
    try { p = JSON.parse(text).data[0] } catch (e) { return }
    function v(k, d) { return p[k] !== undefined ? p[k].data : d }
    ready = true
    name = v("Name", "")
    model = v("Model", "")
    batteryLeft = v("BatteryLeft", -1)
    batteryRight = v("BatteryRight", -1)
    batteryCase = v("BatteryCase", -1)
    wearLeft = v("WearStateLeft", "")
    wearRight = v("WearStateRight", "")
    legacy = p["NoiseControlMode"] === undefined
    if (legacy) {
      mode = localMode
      ambient = localAmbient
      ambientMax = /Buds2Pro|Buds3|Buds4|BudsFe|Buds2/.test(model) ? 2 : -1
    } else {
      mode = v("NoiseControlMode", "")
      ambient = v("AmbientSoundVolume", -1)
      ambientMax = v("AmbientSoundVolumeMax", -1)
    }
    if (pendingMode && pendingMode === mode) pendingMode = ""
  }

  // ---- Changing
  property var _set: Process {
    stderr: StdioCollector { id: setErr }
    onExited: code => {
      if (code !== 0) {
        buds.error = (setErr.text || "").split("\n")[0].replace(/^Call failed: /, "").slice(0, 80)
        buds.pendingMode = ""
        errorClear.restart()
      }
      buds.refresh()
    }
  }
  property var errorClear: Timer { interval: 4000; onTriggered: buds.error = "" }

  function call(args) {
    if (_set.running) return false
    _set.command = ["busctl", "--user", "--timeout=8", "call", service].concat(args)
    _set.running = true
    return true
  }
  function setMode(m) {
    if (preview) { mode = m; return }
    if (!available || m === shownMode) return
    if (legacy) { legacySetMode(m); return }
    pendingMode = m
    if (!call([devPath, devIface, "SetNoiseControlMode", "s", m])) pendingMode = ""
  }
  function setAmbient(n) {
    if (!available || ambientMax < 0) return
    n = Math.max(0, Math.min(ambientMax, n))
    if (preview) { ambient = n; return }
    if (legacy) {
      // Up/down actions only; from an unknown level, step once.
      var up = ambient < 0 ? n > 0 : n > ambient
      appAction(up ? "AmbientVolumeUp" : "AmbientVolumeDown")
      localAmbient = ambient < 0 ? -1 : n
      ambient = localAmbient
      localMode = mode = "AmbientSound"
      return
    }
    if (n === ambient) return
    ambient = n
    call([devPath, devIface, "SetAmbientSoundVolume", "i", String(n)])
  }
  // Off/Ambient/ANC from toggles: turning one on switches the other off.
  function legacySetMode(m) {
    var cur = mode
    if (m === "AmbientSound") appAction("AmbientToggle")
    else if (m === "NoiseReduction") appAction("AncToggle")
    else if (m === "Off") {
      if (cur === "AmbientSound") appAction("AmbientToggle")
      else if (cur === "NoiseReduction") appAction("AncToggle")
      else { error = I18n.t("Önce Ortam sesi ya da Gürültü engelleme seç"); errorClear.restart(); return }
    }
    localMode = mode = m
  }

  function appAction(a) {
    Quickshell.execDetached(["busctl", "--user", "call", service, appPath, appIface, "ExecuteAction", "s", a])
    actionRefresh.restart()
  }
  property var actionRefresh: Timer { interval: 1500; onTriggered: buds.refresh() }
  function toggleFind() {
    finding = !finding
    if (!preview) appAction(finding ? "StartFind" : "StopFind")
  }
  function openApp() {
    Quickshell.execDetached(["busctl", "--user", "call", service, appPath, appIface, "Activate"])
  }

  property double lastStart: 0
  function startApp() {
    if (Date.now() - lastStart < 30000) return
    lastStart = Date.now()
    Quickshell.execDetached(["setsid", "galaxybudsclient", "/StartMinimized"])
  }

  // ---- Keeping up: the app announces changes on its own; poll as a backstop.
  property var _watch: Process {
    running: buds.linked
    command: ["gdbus", "monitor", "--session", "--dest", buds.service, "--object-path", buds.devPath]
    stdout: SplitParser { onRead: changed.restart() }
    onExited: if (buds.linked) restartWatch.restart()
  }
  property var restartWatch: Timer { interval: 3000; onTriggered: if (buds.linked) buds._watch.running = true }
  property var changed: Timer { interval: 150; onTriggered: buds.refresh() }
  property var poll: Timer {
    interval: buds.ready ? 15000 : 3000
    repeat: true
    running: buds.linked
    triggeredOnStart: true
    onTriggered: buds.refresh()
  }
  onLinkedChanged: {
    if (!linked) { ready = false; finding = false; pendingMode = "" }
  }

  property var _scan: Instantiator {
    model: Bluetooth.devices
    delegate: QtObject {
      required property var modelData
      readonly property bool c: modelData.connected
      onCChanged: buds.scan()
      Component.onCompleted: buds.scan()
      Component.onDestruction: Qt.callLater(buds.scan)
    }
  }
}
