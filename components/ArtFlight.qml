import QtQuick

// The album cover travelling between the closed island (its leading slot, or
// the music bubble) and its place on the open music page, so the card grows
// out of the song instead of replacing it. One progress value drives it, so
// closing halfway through an opening simply turns it around.
Item {
  id: flight

  property var island
  property Item stage
  property Item rightBubble
  property Item leftBubble
  property bool active: false       // in the air: the covers at both ends hide
  property real t: 0                // 0 closed island … 1 open card
  property rect from: Qt.rect(0, 0, 0, 0)
  property real fromRadius: 0
  property real spin: 0             // the bubble's record, unwinding

  readonly property rect to: Qt.rect(parent.width / 2 - (island.expandedW - 40) / 2,
                                     island.topY + island.expandedChromeH + 4, 72, 72)

  // Where the cover lives while the island is closed; false when nowhere.
  function origin() {
    var b = island.secondary === "music" ? rightBubble : island.tertiary === "music" ? leftBubble : null
    if (b) {
      var d = b.artSize
      from = Qt.rect(b.restX + (b.width - d) / 2, b.y + (b.height - d) / 2, d, d)
      fromRadius = d / 2
      spin = b.artRotation % 360 > 180 ? b.artRotation % 360 - 360 : b.artRotation % 360
      return true
    }
    if (island.primary !== "music") return false
    var s = Math.round(island.compactH * 0.62), inset = (island.compactH - s) / 2
    from = Qt.rect(parent.width / 2 - island.liveW / 2 + Math.round(inset) + 2, island.topY + inset, s, s)
    fromRadius = 7
    spin = 0
    return true
  }
  function open() {
    if (Theme.reduceMotion || !island.music.available) return
    if (!active) { if (!origin()) return; t = 0 }
    active = true
    run(1, 420)
  }
  function close() {
    if (Theme.reduceMotion || !island.music.available || !origin()) { cancel(); return }
    if (!active) t = 1
    active = true
    run(0, 300)
  }
  function cancel() { anim.stop(); active = false }
  function run(target, ms) { anim.stop(); anim.to = target; anim.duration = ms; anim.start() }

  NumberAnimation {
    id: anim
    target: flight; property: "t"
    easing.type: to === 1 ? Easing.OutBack : Easing.InOutCubic
    easing.overshoot: 0.9
    onFinished: flight.active = false
  }

  function lerp(a, b) { return a + (b - a) * t }
  Art {
    visible: flight.active
    x: flight.lerp(flight.from.x, flight.to.x)
    y: flight.lerp(flight.from.y, flight.to.y)
    width: flight.lerp(flight.from.width, flight.to.width)
    height: width
    radius: flight.lerp(flight.fromRadius, 16)
    rotation: flight.lerp(flight.spin, 0)
    source: island.music.artUrl
  }
}
