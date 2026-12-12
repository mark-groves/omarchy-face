.pragma library

// Hosts with the v1 volume renderer load volume.png beside this module.
// Older hosts and the software scene graph draw the same vector fallback.
var volumeVersion = 1
var STYLES = ["hud", "radar", "holo"]
var DEFAULT_STYLE = "hud"

function scanMs() { return 480 }

function holdMs(state) {
  if (state === "recognized") return 740
  if (state === "notRecognized") return 820
  return 0
}

function frame(size, spec) {
  var s = size / 100
  var scan = spec.state === "scanning"
  var match = spec.state === "recognized"
  if (!scan && !match && spec.state !== "notRecognized") return []
  var role = scan || match ? 0 : 2
  var paths = []
  function stroke(points, width, opacity) {
    var commands = []
    for (var i = 0; i < points.length; i += 2)
      commands.push([i ? 1 : 0, points[i]*s, points[i+1]*s])
    paths.push([0, role, opacity, width*s, commands])
  }
  for (var x = 0; x <= 1; x++)
    for (var y = 0; y <= 1; y++)
      stroke([22+56*x, 12+76*y, 12+76*x, 12+76*y, 12+76*x, 22+56*y], .9, .8)
  if (scan) {
    stroke([28, 47, 29, 36, 33, 28, 40, 23, 50, 21, 60, 23, 67, 28, 71, 36,
            72, 47, 69, 61, 63, 71, 55, 77, 50, 78, 45, 77, 37, 71, 31, 61, 28, 47], 1.4, .84)
    stroke([39, 43, 39, 47], 2, 1)
    stroke([61, 43, 61, 47], 2, 1)
    stroke([43, 63, 47, 65, 53, 65, 57, 63], 1.5, .9)
    var beam = 50 - Math.cos(spec.clock * .0039)*29
    stroke([15, beam, 85, beam], 1.2, 1)
  } else if (match) {
    stroke([30, 50, 45, 65, 70, 36], 3, 1)
  } else {
    stroke([34, 34, 66, 66], 3, 1)
    stroke([34, 66, 66, 34], 3, 1)
  }
  return paths
}
