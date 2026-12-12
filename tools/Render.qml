import QtQuick
import ".."
import "../FaceCardFrame.js" as Art

// Render the actual Qt item. A single argument is the output PNG. With
// --frames, supply an existing directory for a 60 Hz sequence instead.
Window {
  id: win
  readonly property string output: Qt.application.arguments.slice(-1)[0]
  readonly property bool movie: Qt.application.arguments.includes("--frames")
  property int frame: 0
  readonly property int shot: Math.floor(frame / 192)
  readonly property int within: frame % 192
  visible: true
  width: movie ? 720 : 1440
  height: movie ? 720 : 504

  Rectangle {
    id: stage
    anchors.fill: parent
    color: "#080d17"

    Repeater {
      model: win.movie ? 1 : 3
      Scan {
        required property int index
        width: win.movie ? 640 : 432
        height: width
        anchors.verticalCenter: parent.verticalCenter
        x: win.movie ? 40 : 36 + index * 468
        style: win.movie ? Art.STYLES[win.shot] : "hud"
        // Show a second pass of the beam and two fast, nearly frontal results.
        clockMs: win.movie ? win.within * 1000/60 : (index === 0 ? 1788 : 1175)
        elapsedMs: win.movie ? Math.max(0,clockMs - 2200) : 655
        cardState: win.movie
          ? (clockMs < 2200 ? "scanning" : win.shot === 1 ? "notRecognized" : "recognized")
          : ["scanning", "recognized", "notRecognized"][index]
        opacity: win.movie ? Math.min(1,win.within/10,(192-win.within)/8) : 1
      }
    }
  }

  function capture() {
    const started = stage.grabToImage(image => {
      const file = movie ? output + "/" + String(frame).padStart(4, "0") + ".png" : output
      if (!image.saveToFile(file)) { Qt.exit(1); return }
      if (!movie || frame === 575) { Qt.quit(); return }
      frame++
      Qt.callLater(win.capture)
    })
    if (!started) Qt.exit(1)
  }

  Timer { running: true; interval: 200; onTriggered: win.capture() }
}
