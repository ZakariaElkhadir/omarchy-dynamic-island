import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "components"

// Optional bar widget: an empty space as wide as the island.
//
// The island floats over the middle of the bar, so whatever the bar shows
// there is covered when the island grows. With this in the bar's `center`
// section, Omarchy keeps the space centred under the island and the widgets
// in `centerBegin` and `centerEnd` sit against its edges: they slide out
// with the island's own spring, and back when it shrinks.
//
// It takes no room anywhere it would not line up with the island: in another
// section, on a bar that is not at the top, on a monitor without the island.
BarWidget {
  id: root
  moduleName: "io.github.zakariaelkhadir.dynamic-island"

  readonly property var surface: QsWindow.window
  readonly property bool lined: fixedEdge === "center" && !vertical
    && (!bar || bar.position === undefined || bar.position === "top")
    && BarRoom.extent > 0 && !!surface && !!surface.screen && surface.screen.name === BarRoom.screen

  implicitWidth: lined ? Math.round(BarRoom.extent + Style.space(8) * 2) : 0
  implicitHeight: lined ? Style.space(20) : 0

  // ---- Omarchy's calendar, under the island: with this widget on the bar
  // the bar clock is usually gone, so a right click on the island opens the
  // clock's own popup. The same open/close contract the clock gives the bar.
  readonly property var panel: panelLoader.item
  readonly property bool opened: panel ? panel.opened === true : false
  function open() { if (panel) panel.open() }
  function close() { if (panel) panel.close() }
  function togglePanel() { if (panel) panel.toggle() }
  readonly property bool popoutSwitchClosing: panel ? panel.popoutSwitchClosing === true : false
  function closeForPopoutSwitch() { if (panel) panel.closeForPopoutSwitch() }
  // No open-panel dot: it would sit under the island.
  readonly property real openPanelIndicatorWidth: 0
  readonly property real openPanelIndicatorHeight: 0

  readonly property bool hosting: lined && !!panel
  onHostingChanged: {
    if (hosting) BarRoom.calendar = togglePanel
    else if (BarRoom.calendar === togglePanel) BarRoom.calendar = null
  }
  Component.onDestruction: if (BarRoom.calendar === togglePanel) BarRoom.calendar = null

  Item {
    id: anchor
    anchors.centerIn: parent
    width: Math.min(parent.width, Style.space(130))
    height: parent.height
  }
  function injectPanel() {
    if (!panel) return
    if ("bar" in panel) panel.bar = root.bar
    if ("settings" in panel) panel.settings = ({ id: "omarchy.clock" })
    if ("anchorItem" in panel) panel.anchorItem = anchor
    if ("hostWidget" in panel) panel.hostWidget = root
  }
  onBarChanged: injectPanel()
  Loader {
    id: panelLoader
    active: root.lined
    visible: false
    source: "file://" + (Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy") + "/shell/plugins/panels/clock/Panel.qml"
    onLoaded: { root.injectPanel(); Qt.callLater(root.injectPanel) }
  }
}
