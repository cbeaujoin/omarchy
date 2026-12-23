.pragma library
import "kits.js" as Kits

// The single animation library for the Omi voice effect.
//
// Everything that knows an animation's name or which mode belongs to which
// phase lives here: the phase→mode map from the kit's app.json state_faces,
// its app-level idle moods, and the few effects the avatar draws itself.
//
// `Kits.kits` / `Kits.apps` come from kits.js (kit.json + app.json bundled).
// `avatar` selects the pack; `app` carries our tables (state_faces, idle
// moods, anchors, motion capabilities) so the kit stays pure design data.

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

function kit(avatar) {
  return Kits.kits[avatar] || Kits.kits[Kits.defaultAvatar] || {}
}

function app(avatar) {
  return Kits.apps[avatar] || Kits.apps[Kits.defaultAvatar] || {}
}

function name(avatar) {
  var meta = app(avatar)
  return String(meta.name || avatar || "")
}

function faces(avatar) {
  var out = []
  var raw = kit(avatar).modes || []
  for (var i = 0; i < raw.length; i++) {
    var mode = raw[i]
    out.push({
      id: String(mode.id),
      name: String(mode.name || mode.id),
      group: String(mode.group || ""),
      label: String(mode.label || ""),
      kind: String(mode.kind || "state")
    })
  }
  return out
}

function all(avatar) {
  return faces(avatar).concat(effects)
}

function sorted(avatar) {
  var list = all(avatar)
  list.sort(function (a, b) {
    var ga = groupOrder.indexOf(a.group)
    var gb = groupOrder.indexOf(b.group)
    if (ga !== gb) return ga - gb
    return String(a.name).localeCompare(String(b.name))
  })
  return list
}

function find(avatar, id) {
  var list = all(avatar)
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === id) return list[i]
  }
  return null
}

function label(avatar, id) {
  var found = find(avatar, id)
  return found ? found.label : ""
}

function hasMode(avatar, id) {
  var raw = kit(avatar).modes || []
  for (var i = 0; i < raw.length; i++) {
    if (String(raw[i].id) === String(id)) return true
  }
  return false
}

// Phase → kit mode id, from the active character's state_faces table.
// The engine's phase enum (idle/listening/thinking/speaking/error) maps
// 1:1; warning and question are added for destructive confirmation and
// screen-question reactions.
function modeFor(avatar, status) {
  var map = app(avatar).state_faces || {}
  if (map[status]) return map[status]
  if (map.idle) return map.idle
  var modes = kit(avatar).modes || []
  return modes.length ? String(modes[0].id) : "logo"
}

// One loop of a mode's own animations (duration + rest), in milliseconds.
// Used by the idle listening pulse: three loops, pause, repeat.
function loopMs(avatar, id) {
  var raw = kit(avatar).modes || []
  var animations = kit(avatar).animations || {}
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

function hold(avatar, id) {
  var raw = kit(avatar).modes || []
  for (var i = 0; i < raw.length; i++) {
    if (String(raw[i].id) === id) {
      var held = Number(raw[i].hold)
      return isFinite(held) && held > 0 ? held : 1.6
    }
  }
  return 1.5
}

if (typeof module !== "undefined") module.exports = {
  modeFor: modeFor,
  loopMs: loopMs,
  hold: hold,
  label: label,
  hasMode: hasMode
};
