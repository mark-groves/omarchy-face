#!/usr/bin/env node
'use strict'

// Load the value module the way an older shell does. No Qt objects are in scope.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const src = fs.readFileSync(path.join(__dirname, '../FaceCardFrame.js'), 'utf8')
const art = new Function(src.replace(/^\.pragma library/, '') +
  '\nreturn { frame, holdMs, scanMs, volumeVersion }')()

assert.equal(art.volumeVersion, 1)
assert(art.scanMs() > 0 && art.scanMs() <= 3000)
assert.equal(art.holdMs('scanning'), 0)
assert.deepEqual(art.frame(220, { state: 'idle' }), [])

for (const side of [110, 220, 440]) {
  function paint(state, clock) {
    const ops = art.frame(side, { state, clock, elapsed: clock })
    assert(ops.length > 0 && ops.length <= 6000)
    for (const [type, role, alpha, width, commands] of ops) {
      assert.equal(type, 0)
      assert.equal(role, state === 'notRecognized' ? 2 : 0)
      assert(alpha > 0 && alpha <= 1 && width > 0 && width < side)
      assert(commands.length > 1 && commands.length <= 600)
      for (const [index, [op, x, y]] of commands.entries()) {
        assert.equal(op, index === 0 ? 0 : 1)
        for (const v of [x, y]) assert(Number.isFinite(v) && v >= 0 && v <= side)
      }
    }
    return ops
  }

  assert.notDeepEqual(paint('scanning', 0), paint('scanning', 460))
  for (const state of ['recognized', 'notRecognized']) {
    const ms = art.holdMs(state)
    assert(ms > 0 && ms <= 2000)
    assert.deepEqual(paint(state, 0), paint(state, ms))
  }
  // The two verdicts must be distinguishable even in a monochrome theme.
  const paths = state => paint(state, 500).map(op => op[4])
  assert.notDeepEqual(paths('recognized'), paths('notRecognized'))
}
console.log('ok   face timings and software / legacy paint contract')
