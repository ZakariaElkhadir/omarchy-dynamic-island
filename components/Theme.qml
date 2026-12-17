pragma Singleton
import QtQuick

// Visual language of the island. Three modes, each with or without Liquid Glass:
//   dark   black shape, white content (the real Dynamic Island)
//   light  white shape, near-black content (iOS light appearance)
//   theme  the Omarchy theme's colors, on the dark or light mode's structure,
//          whichever its background calls for (`themed`, set by Island.qml)
// Every color below follows `light`; pages use these instead of literals.
QtObject {
  id: theme

  // Set from config. Springs become short fades and nothing wobbles or shakes.
  property bool reduceMotion: false
  property bool mascot: true     // Claude Code as its mascot instead of the spinner glyph

  property color bg: "#000000"
  // Light appearance (white island, dark content).
  property bool light: false
  // Liquid Glass theme on: surfaces get GlassSheen, popups turn translucent.
  property bool glass: false

  // Following the Omarchy theme: its palette, handed over by Island.qml.
  property bool themed: false
  property color themeInk: "#ffffff"
  property color themeAccent: "#0A84FF"
  property color themeUrgent: "#FF453A"
  property color themeWarning: "#FF9F0A"

  function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
  // WCAG luminance and contrast.
  function luminance(c) {
    var f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
  }
  function contrast(a, b) {
    var x = luminance(a), y = luminance(b)
    return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
  }
  // `c`, moved toward the far end (white or black) until it reads on the island.
  function readable(c, ratio) {
    var end = light ? Qt.rgba(0, 0, 0, 1) : Qt.rgba(1, 1, 1, 1), out = c
    for (var i = 1; i <= 10 && contrast(out, bg) < ratio; i++) out = mix(c, end, i / 10)
    return out
  }

  // Content ink: white on dark, near-black on light. ink(a) is it at alpha a.
  readonly property color inkColor: themed ? readable(themeInk, 7) : light ? "#1d1d1f" : "#ffffff"
  function ink(a) { return Qt.rgba(inkColor.r, inkColor.g, inkColor.b, a) }
  // Themed surfaces: halfway between the text and the accent.
  function tinted(a) { var c = mix(inkColor, blue, 0.5); return Qt.rgba(c.r, c.g, c.b, a) }
  readonly property color fg: inkColor
  readonly property color secondary: ink(light ? 0.62 : 0.62)
  readonly property color tertiary: ink(light ? 0.42 : 0.40)
  readonly property color fill: themed ? tinted(light ? 0.10 : 0.15) : ink(light ? 0.07 : 0.12)
  readonly property color fillHover: themed ? tinted(light ? 0.16 : 0.24) : ink(light ? 0.12 : 0.20)
  readonly property color fillPressed: themed ? tinted(light ? 0.22 : 0.32) : ink(light ? 0.18 : 0.28)
  readonly property color hairline: ink(light ? 0.10 : 0.08)
  // The island's own edge, and borders of popups and cards.
  readonly property color edge: themed ? Qt.rgba(blue.r, blue.g, blue.b, 0.38) : ink(light ? 0.12 : 0.07)
  // Popup menus (language, theme, player list).
  readonly property color popup: themed ? Qt.rgba(raised.r, raised.g, raised.b, glass ? 0.94 : 1) : glass ? (light ? Qt.rgba(0.98, 0.98, 0.99, 0.94) : Qt.rgba(0.11, 0.11, 0.12, 0.88))
                                       : (light ? "#ffffff" : "#1c1c1e")
  readonly property color raised: mix(bg, inkColor, 0.07)
  // Small chips over content (e.g. the remove button on a shelf tile).
  readonly property color chip: themed ? mix(bg, inkColor, 0.2) : light ? "#e5e5ea" : "#3a3a3c"
  // Text on a solid colored (prominent) button.
  readonly property color onTint: themed ? (luminance(blue) > 0.3 ? "#000000" : "#ffffff") : light ? "#ffffff" : "#000000"
  readonly property color focusRing: themed ? blue : light ? "#007AFF" : "#0A84FF"

  // iOS system colors, per appearance. Themed, the status colors lean toward
  // the theme's own but keep their meaning; `blue` is the accent.
  readonly property color orange: themed ? readable(mix(Qt.color(light ? "#FF9500" : "#FF9F0A"), themeWarning, 0.35), light ? 2 : 3) : light ? "#FF9500" : "#FF9F0A"
  readonly property color green: light ? "#34C759" : "#30D158"
  readonly property color red: themed ? readable(mix(Qt.color(light ? "#FF3B30" : "#FF453A"), themeUrgent, 0.35), 3) : light ? "#FF3B30" : "#FF453A"
  readonly property color blue: themed ? readable(themeAccent, 3.5) : light ? "#007AFF" : "#0A84FF"
  readonly property color claude: "#D97757"       // official Claude brand color
  readonly property color claudeGlow: "#F0B49B"   // Claude Code's shimmer band

  // The Omarchy system font (`omarchy-font-current`), set by Island.qml.
  property string font: "JetBrainsMono Nerd Font"
  readonly property string mono: font
  readonly property string icons: "JetBrainsMono Nerd Font"

  readonly property string claudeLogo: Qt.resolvedUrl("../icons/brand/claude.svg")

  // Spring presets. QML's SpringAnimation is a damped harmonic oscillator;
  // these approximate SwiftUI's .spring(response:dampingFraction:) curves the
  // Dynamic Island uses: a lively open with a small overshoot and a firmer,
  // nearly critically damped close.
  readonly property real openSpring: 3.6
  readonly property real openDamping: 0.27
  readonly property real closeSpring: 4.6
  readonly property real closeDamping: 0.36
  // Size changes while already open (switching tabs): no visible bounce.
  readonly property real resizeSpring: 4.4
  readonly property real resizeDamping: 0.62
  readonly property real snapSpring: 6.0
  readonly property real snapDamping: 0.42
  readonly property real mass: 1.0

  function ms(value) { return reduceMotion ? Math.min(value, 90) : value }
}
