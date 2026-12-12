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
    anchors.fill: parent
    enterMs: 0
    exitMs: 0
  }

  TestCase {
    name: "FaceScan"
    when: windowShown

    function capture(state, ms) {
      scan.cardState = state
      scan.clockMs = ms
      scan.elapsedMs = ms
      waitForRendering(scan, 80)
      return grabImage(scan)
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

    function test_reducedMotion() {
      scan.reducedMotion = true
      const a = capture("scanning", 0)
      verify(a.equals(capture("scanning", 690)), "single static scan pose")
      verify(!a.equals(capture("recognized", 0)), "verdict visible immediately")
    }

    function test_schedule() {
      panel.reducedMotion = true
      panel.show("scanning")
      panel.show("notRecognized")
      compare(panel.shownState, "notRecognized")
      tryCompare(panel, "phase", "closed", 2000)
      compare(panel.lastProbe.ticks, 0)
      panel.reducedMotion = false
      panel.show("scanning")
      panel.show("recognized")
      compare(panel.shownState, "scanning")
      tryCompare(panel, "shownState", "recognized", 1200)
      tryCompare(panel, "phase", "closed", 2000)
      verify(panel.lastProbe.ticks > 0)
    }
  }
}
