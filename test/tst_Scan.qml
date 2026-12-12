import QtQuick
import QtTest
import ".."

Item {
  width: 220
  height: 220

  Scan {
    id: scan
    anchors.fill: parent
  }

  CardFace {
    id: panel
    // Match Card.qml, where the panel positions the card but doesn't size it.
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    side: 184
    enterMs: 0
    exitMs: 0
  }

  TestCase {
    name: "FaceScan"
    when: windowShown

    function capture(state, ms, elapsed = ms) {
      scan.cardState = state
      scan.clockMs = ms
      scan.elapsedMs = elapsed
      waitForRendering(scan, 80)
      return grabImage(scan)
    }

    function test_fallbackPalette() {
      if (scan.accelerated) return
      const accent = String(scan.accent)
      const error = String(scan.errorColor)
      try {
        scan.reducedMotion = true
        capture("scanning", 0)
        scan.accent = "#00ff00"
        tryVerify(() => {
          const eye = grabImage(scan).pixel(86, 99)
          return eye.g > eye.b + .5
        }, 500, "a still scan follows the accent")
        capture("notRecognized", 0)
        scan.errorColor = "#0000ff"
        tryVerify(() => {
          const cross = grabImage(scan).pixel(110, 110)
          return cross.b > cross.r + .5
        }, 500, "a still miss follows the error colour")
      } finally {
        scan.reducedMotion = false
        scan.accent = accent
        scan.errorColor = error
      }
    }

    function test_frames() {
      compare(scan.accelerated, scan.GraphicsInfo.api !== GraphicsInfo.Software)
      const a = capture("scanning", 230)
      const b = capture("scanning", 600)
      verify(!a.equals(b), "the scan moves")
      const match = capture("recognized", 670)
      const miss = capture("notRecognized", 670)
      verify(!match.equals(miss) && !a.equals(match) && !a.equals(miss))
      if (scan.accelerated) {
        // Sample inside the silhouette, away from the dial and badge. A
        // missing volume can leave a convincing animated dial around a void.
        let green = 0, red = 0
        for (let y = 65; y < 135; y += 3) {
          for (let x = 82; x < 138; x += 3) {
            const m = match.pixel(x, y)
            const e = miss.pixel(x, y)
            if (m.g > m.r + .10) green++
            if (e.r > e.g + .10) red++
          }
        }
        verify(green > 80 && red > 80, "a lit head in both results")
        scan.style = "radar"
        const radar = capture("scanning", 230)
        scan.style = "holo"
        const holo = capture("scanning", 230)
        verify(!radar.equals(a) && !holo.equals(a) && !radar.equals(holo))
      }
    }

    // Compare the contours at the nose and cheeks, inside the moving dial.
    function contourDifference(a, b) {
      let difference = 0
      for (let y = 84; y < 132; y += 2)
        for (let x = 84; x < 136; x += 2)
          difference += Math.abs(a.pixel(x, y).g - b.pixel(x, y).g)
      return difference
    }

    function test_matchPose() {
      if (!scan.accelerated) return
      scan.style = "holo"
      scan.reducedMotion = false
      // Compare both directions of travel to a match at the centre.
      // Allow for the small highlights that keep moving on the surface.
      const front = capture("recognized", 525 + 650, 650)
      for (const ms of [482, 654, 737, 1542, 2586, 4150]) {
        const start = capture("scanning", ms)
        verify(start.equals(capture("recognized", ms, 0)), "continuous first frame at " + ms)
        const next = capture("recognized", ms + 16, 16)
        const middle = capture("recognized", ms + 200, 200)
        const late = capture("recognized", ms + 650, 650)
        verify(contourDifference(start, next) < contourDifference(start, late) / 2,
          "no first-frame jump at " + ms)
        verify(contourDifference(front, late) < contourDifference(front, middle) / 4,
          "turn finishes facing forward at " + ms)
      }
    }

    function test_reducedMotion() {
      scan.reducedMotion = true
      const a = capture("scanning", 0)
      verify(a.equals(capture("scanning", 690)), "single static scan pose")
      verify(!a.equals(capture("recognized", 0)), "verdict visible immediately")
    }

    function test_schedule() {
      compare(panel.width, panel.side)
      compare(panel.height, panel.side)
      panel.reducedMotion = true
      const closed = grabImage(panel)
      panel.show("scanning")
      tryVerify(() => !closed.equals(grabImage(panel)), 500, "the standalone card draws the scan")
      panel.show("notRecognized")
      compare(panel.shownState, "notRecognized")
      tryCompare(panel, "phase", "closed", 2000)
      compare(panel.lastProbe.ticks, 0)
      tryVerify(() => closed.equals(grabImage(panel)), 500, "the card disappears after the result")
      panel.reducedMotion = false
      panel.enterMs = 180
      panel.exitMs = 120
      panel.show("scanning")
      panel.show("recognized")
      compare(panel.shownState, "scanning")
      tryCompare(panel, "shownState", "recognized", 1200)
      tryCompare(panel, "phase", "closed", 2000)
      verify(panel.lastProbe.ticks > 0)
    }
  }
}
