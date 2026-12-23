.pragma library

// The single animation library for the Omi voice effect.
//
// Everything that knows an animation's name or which mode belongs to which
// phase lives here: the phase→mode map from the kit's app.json state_faces,
// its app-level idle moods, and the few effects the avatar draws itself.
//
// Unlike omikomorebi's version, this file does not import kits.js. The
// caller (OmiAvatar.qml) passes the kit/apps data directly, so qmllint can
// lint this file without resolving the kits module.

var effects = [
  {
    id: "settings",
    name: "Settings wheel",
    group: "State faces",
    label: "The character is adjusting",
    kind: "effect"
  },
  {
    id: "warning",
    name: "Destructive warning",
    group: "State faces",
    label: "The character is awaiting confirmation",
    kind: "effect"
  },
  {
    id: "question",
    name: "Screen question",
    group: "State faces",
    label: "The character is asking about the screen",
    kind: "effect"
  }
]

var groupOrder = [
  "Core", "System states", "Thinking", "Notifications", "Emotions",
  "Actions", "Requests", "State faces", ""
]

function app(stateFaces) {
  return stateFaces || {}
}

// Phase → kit mode id, from the state_faces table.
// The engine's phase enum (idle/listening/thinking/speaking/error) maps
// 1:1; warning and question are added for destructive confirmation and
// screen-question reactions.
function modeFor(stateFaces, status) {
  var map = stateFaces || {}
  if (map[status]) return map[status]
  if (map.idle) return map.idle
  return "idle"
}

// One loop of a mode's own animations (duration + rest), in milliseconds.
// Used by the idle listening pulse: three loops, pause, repeat.
function loopMs(kitData, id) {
  var raw = kitData.modes || []
  var animations = kitData.animations || {}
  for (var i = 0; i < raw.length; i++) {
    if (String(raw[i].id) !== id) continue
    var longest = 0
    var pieces = raw[i].pieces || []
    for (var j = 0; j < pieces.length; j++) {
      var animName = pieces[j].anim
      if (animName === "eye" || animName === "brow" || animName === "aura") continue
      var anim = animations[animName]
      if (!anim) continue
      var total = (Number(anim.duration) || 0) + (Number(anim.rest) || 0)
      if (total > longest) longest = total
    }
    return longest > 0 ? longest * 1000 : 2000
  }
  return 2000
}

function hold(kitData, id) {
  var raw = kitData.modes || []
  for (var i = 0; i < raw.length; i++) {
    if (String(raw[i].id) === id) {
      var held = Number(raw[i].hold)
      return isFinite(held) && held > 0 ? held : 1.6
    }
  }
  return 1.5
}

function label(stateFaces, id) {
  var map = stateFaces || {}
  for (var key in map) {
    if (map[key] === id) return key
  }
  return id
}

if (typeof module !== "undefined") module.exports = {
  modeFor: modeFor,
  loopMs: loopMs,
  hold: hold,
  label: label
};
