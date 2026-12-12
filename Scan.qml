import QtQuick
import "FaceCardFrame.js" as Art

// Stateless. The caller owns elapsed time so a standalone preview, the live
// card and a frame grabbed at a precise instant all use the same renderer.
Item {
  id: root

  property color accent: "#1e66f5"
  property color errorColor: "#d20f39"
  property string cardState: "scanning"
  property string style: Art.DEFAULT_STYLE
  property real clockMs: 0
  property real elapsedMs: 0
  property bool reducedMotion: false

  readonly property bool hardware: GraphicsInfo.api !== GraphicsInfo.Software
  readonly property bool accelerated: root.hardware && field.status === Image.Ready && scan.status !== ShaderEffect.Error

  Image {
    id: field
    visible: false
    source: root.hardware ? Qt.resolvedUrl("volume.png") : ""
    sourceSize: Qt.size(1536, 2048)
  }

  ShaderEffect {
    id: scan
    anchors.fill: parent
    visible: root.accelerated
    property var volume: field
    property color accent: root.accent
    property color errorColor: root.errorColor
    property real seconds: root.reducedMotion ? .31 : root.clockMs / 1000
    property real result: (root.cardState === "recognized" ? 1 : root.cardState === "notRecognized" ? -1 : 0)
      * (root.reducedMotion ? .70 : root.elapsedMs / 1000)
    property real mode: Art.STYLES.indexOf(root.style)
    fragmentShader: Qt.resolvedUrl("scan.frag.qsb")
  }

  Rectangle {
    anchors.fill: parent
    visible: !root.accelerated
    radius: width * .06
    color: "#070e1b"

    Canvas {
      id: fallback
      anchors.fill: parent
      // Keep dark theme colours legible against the fixed night background.
      readonly property color ink: Qt.tint(root.accent, "#4078dcff")
      readonly property color missInk: Qt.tint(root.errorColor, "#40ff6d78")
      onInkChanged: requestPaint()
      onMissInkChanged: requestPaint()
      onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.lineCap = "round"
        ctx.lineJoin = "round"
        const paths = Art.frame(width, { state: root.cardState, clock: scan.seconds * 1000 })
        for (const op of paths) {
          ctx.strokeStyle = op[1] === 2 ? missInk : ink
          ctx.globalAlpha = op[2]
          ctx.lineWidth = op[3]
          ctx.beginPath()
          for (const p of op[4]) {
            if (p[0] === 0) ctx.moveTo(p[1], p[2])
            else ctx.lineTo(p[1], p[2])
          }
          ctx.stroke()
        }
      }
      Connections {
        target: root
        enabled: !root.accelerated
        function onClockMsChanged() { fallback.requestPaint() }
        function onCardStateChanged() { fallback.requestPaint() }
      }
    }
  }
}
