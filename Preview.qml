import QtQuick
import "FaceCardFrame.js" as Art

// Offline inspection. No Quickshell, PAM, journal or configuration changes.
Window {
  id: window
  visible: true
  width: 540
  height: 640
  minimumWidth: 330
  minimumHeight: 430
  color: "#080d17"
  title: "Omarchy Face"

  property int styleIndex: Math.max(0, Art.STYLES.indexOf(Qt.application.arguments.slice(-1)[0]))
  property real time: 0
  property bool paused: false
  property bool miss: false
  readonly property string verdict: miss ? "notRecognized" : "recognized"
  readonly property bool scanning: time < 2400
  readonly property real end: 2400 + Art.holdMs(verdict) + 120

  function pick(i) {
    styleIndex = i
    time = 0
    paused = false
  }

  FrameAnimation {
    running: window.visible && !window.paused
    onTriggered: {
      window.time += frameTime * 1000
      if (window.time >= window.end) {
        window.time = 0
        window.miss = !window.miss
      }
    }
  }

  component Label: Text {
    color: "#91a7bd"
    textFormat: Text.PlainText
    font.family: "monospace"
    font.pixelSize: 12
  }

  Item {
    anchors.fill: parent
    focus: true
    Keys.onPressed: event => {
      if (event.key === Qt.Key_Escape) Qt.quit()
      else if (event.key === Qt.Key_Space) window.paused = !window.paused
      else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_3) window.pick(event.key - Qt.Key_1)
      else if (event.key === Qt.Key_Right || event.key === Qt.Key_Left) {
        window.paused = true
        window.time = Math.max(0, Math.min(window.end, window.time + (event.key === Qt.Key_Right ? 1 : -1) * 1000/60))
      } else return
      event.accepted = true
    }

    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: scan.top
      anchors.bottomMargin: 20
      spacing: 26
      Repeater {
        model: ["Lattice", "Radar", "Contours"]
        Label {
          required property int index
          required property string modelData
          text: (index + 1) + "  " + modelData
          color: window.styleIndex === index ? "#96edff" : "#91a7bd"
          TapHandler { onTapped: window.pick(index) }
        }
      }
    }

    Scan {
      id: scan
      anchors.centerIn: parent
      width: Math.min(parent.width - 48, parent.height - 160)
      height: width
      clockMs: window.time
      elapsedMs: window.scanning ? window.time : window.time - 2400
      style: Art.STYLES[window.styleIndex]
      cardState: window.scanning ? "scanning" : window.verdict
      opacity: Math.min(1, window.time/160, (window.end-window.time)/120)
      TapHandler { onTapped: window.paused = !window.paused }
    }

    Label {
      anchors.top: scan.bottom
      anchors.topMargin: 18
      anchors.horizontalCenter: parent.horizontalCenter
      text: window.paused ? "Space to play    ← → to step" : "Space to pause"
    }
  }
}
