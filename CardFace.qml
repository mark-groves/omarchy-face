import QtQuick
import "FaceCardFrame.js" as FaceCard
import "CardSchedule.js" as Schedule

// The panel owns visibility. A single deadline handles event scheduling even
// when no frames are being presented. The shader receives only two clocks.
Item {
  id: root

  property int side: 220
  property string style: FaceCard.DEFAULT_STYLE
  property color accent: "#1e66f5"
  property color errorColor: "#d20f39"
  property bool reducedMotion: false
  readonly property string renderer: card.accelerated ? "volume" : "vector"
  property int enterMs: 180
  property int exitMs: 120
  property var easeOut: [0.23, 1.0, 0.32, 1.0, 1.0, 1.0]
  // Named in the probe lines.
  property string surface: "sudo"
  property string windowName: ""

  // The window must be mapped while this holds: from the first event of a
  // showing until its exit has played out.
  readonly property bool needsWindow: root.schedule.phase !== "closed"
  readonly property string phase: root.schedule.phase
  readonly property string shownState: root.schedule.phase === "closed" ? "" : root.schedule.state
  readonly property int queued: root.schedule.queue.length
  // The last finished showing's face-probe object, for `face-card stats`.
  property var lastProbe: null

  implicitWidth: root.side
  implicitHeight: root.side

  // A scan that never gets a verdict leaves after howdy's timeout (its
  // timeouts land 4.2 to 4.4 s after the scan start) and a margin for journal
  // delivery.
  readonly property int noVerdictMs: 5000
  readonly property var timing: ({
    scanMs: root.reducedMotion ? 0 : FaceCard.scanMs(),
    noVerdictMs: root.noVerdictMs,
    beatMs: FaceCard.holdMs
  })

  property var schedule: Schedule.initial()

  // scanning | recognized | notRecognized | cancel
  function show(state) {
    root.apply(Schedule.input(root.schedule, state, Date.now(), root.timing))
  }

  // Leaves now, dropping anything queued.
  function close() {
    root.apply(Schedule.close(root.schedule))
  }

  function advance() {
    const next = Schedule.advance(root.schedule, Date.now(), root.timing)
    if (next === root.schedule) root.armDeadline()
    else root.apply(next)
  }

  function apply(next) {
    var prev = root.schedule
    if (next === prev) return
    var now = Date.now()
    root.nowMs = now
    root.schedule = next
    if (prev.phase === "closed" && next.phase !== "closed") root.beginShowing(now)
    if (next.phase === "open" && (prev.phase !== "open" || prev.state !== next.state || prev.since !== next.since))
      root.noteState(next.state, now)
    if (next.phase === "open" && prev.phase === "closing") root.enter()
    if (next.phase === "closed" && prev.phase !== "closed") root.endShowing(now)
    root.armDeadline()
    if (next.phase === "closing" && prev.phase !== "closing") {
      root.noteState("closing", now)
      root.leave()
    }
  }

  // A real scan can be cancelled, finish early, or time out without a verdict.
  Timer {
    id: deadlineTimer
    onTriggered: root.advance()
  }

  function armDeadline() {
    var at = Schedule.deadline(root.schedule, root.timing)
    if (at <= 0) {
      deadlineTimer.stop()
      return
    }
    deadlineTimer.interval = Math.max(1, Math.ceil(at - Date.now()))
    deadlineTimer.restart()
  }

  // --- a showing -----------------------------------------------------------

  property real nowMs: 0
  property real showingStart: 0
  property var stats: null
  property var firstRect: null
  property bool moved: false
  property real lastSwapAt: 0

  function beginShowing(now) {
    root.showingStart = now
    root.firstRect = null
    root.pendingStates = []
    root.moved = false
    root.lastSwapAt = 0
    root.stats = { shownAt: now, firstSwapAt: 0, swaps: 0, ticks: 0, gaps: [] }
    root.enter()
  }

  function endShowing(now) {
    root.noteState("hidden", now)
    // A showing that never presented still logs its states, with whatever
    // place the card has now.
    root.flushStates()
    var s = root.stats
    if (!s) return
    var line = {
      surface: root.surface,
      shownAt: s.shownAt,
      firstSwapAt: s.firstSwapAt,
      hiddenAt: now,
      swaps: s.swaps,
      ticks: s.ticks,
      swapGapMs: { p50: root.percentile(s.gaps, 0.5), p95: root.percentile(s.gaps, 0.95), max: root.percentile(s.gaps, 1) },
      renderer: root.renderer,
      moved: root.moved
    }
    root.lastProbe = line
    console.log("face-probe " + JSON.stringify(line))
    root.stats = null
  }


  function percentile(list, p) {
    if (!list.length) return 0
    var sorted = list.slice().sort(function (a, b) { return a - b })
    return sorted[Math.min(sorted.length - 1, Math.round(p * (sorted.length - 1)))]
  }

  // The card's place in its window, whatever its entrance scale is doing.
  function cardRect() {
    var p = root.mapToItem(null, 0, 0)
    return { x: Math.round(p.x), y: Math.round(p.y), w: root.side, h: root.side }
  }

  // State changes wait for a presented frame before they are logged: a card
  // shown in a window the compositor has not configured yet has no place in
  // it, so its first rect would be wrong. The time is still the change's.
  property var pendingStates: []

  function noteState(state, now) {
    var pending = root.pendingStates.slice()
    pending.push({ state: state, t: now })
    root.pendingStates = pending
    if (root.stats && root.stats.firstSwapAt > 0) root.flushStates()
  }

  function flushStates() {
    if (!root.pendingStates.length) return
    var rect = root.cardRect()
    if (!root.firstRect) root.firstRect = rect
    else if (rect.x !== root.firstRect.x || rect.y !== root.firstRect.y || rect.w !== root.firstRect.w || rect.h !== root.firstRect.h)
      root.moved = true
    var pending = root.pendingStates
    root.pendingStates = []
    for (var i = 0; i < pending.length; i++) {
      var event = { surface: root.surface, state: pending[i].state, t: pending[i].t, rect: rect, window: root.windowName }
      console.log("face-probe-event " + JSON.stringify(event))
    }
  }

  Connections {
    target: root.Window.window
    function onFrameSwapped() {
      var s = root.stats
      if (!s || root.schedule.phase === "closed") return
      var now = Date.now()
      s.swaps++
      if (root.lastSwapAt > 0 && s.gaps.length < 2000) s.gaps.push(now - root.lastSwapAt)
      root.lastSwapAt = now
      if (s.firstSwapAt === 0) s.firstSwapAt = now
      if (s.firstSwapAt > 0) root.flushStates()
    }
  }

  // --- motion ----------------------------------------------------------------

  function enter() {
    exitAnimation.stop()
    // A zero-duration render-thread animator can leave the card transparent.
    if (root.enterMs <= 0) {
      card.opacity = 1
      card.scale = 1
      return
    }
    enterAnimation.restart()
  }

  function leave() {
    enterAnimation.stop()
    if (root.exitMs <= 0) {
      card.opacity = 0
      card.scale = 0.97
      root.apply(Schedule.finishClose(root.schedule))
      return
    }
    exitAnimation.restart()
  }

  ParallelAnimation {
    id: enterAnimation
    OpacityAnimator { target: card; to: 1; duration: root.enterMs; easing.type: Easing.OutCubic }
    ScaleAnimator { target: card; to: 1; duration: root.enterMs; easing.type: Easing.Bezier; easing.bezierCurve: root.easeOut }
  }

  ParallelAnimation {
    id: exitAnimation
    OpacityAnimator { target: card; to: 0; duration: root.exitMs; easing.type: Easing.OutCubic }
    ScaleAnimator { target: card; to: 0.97; duration: root.exitMs; easing.type: Easing.OutCubic }
    onFinished: root.apply(Schedule.finishClose(root.schedule))
  }

  FrameAnimation {
    running: root.needsWindow && !root.reducedMotion
    onTriggered: {
      if (root.stats) root.stats.ticks++
      root.nowMs = Date.now()
    }
  }

  Scan {
    id: card
    anchors.fill: parent
    opacity: 0
    scale: 0.97
    style: root.style
    accent: root.accent
    errorColor: root.errorColor
    cardState: root.shownState
    clockMs: Math.max(0, root.nowMs - root.showingStart)
    elapsedMs: Math.max(0, root.nowMs - root.schedule.since)
    reducedMotion: root.reducedMotion
  }
}
