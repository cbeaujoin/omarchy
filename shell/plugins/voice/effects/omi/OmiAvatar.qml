import QtQuick
import "kits.js" as Kits
import "omi.js" as OmiPlayer
import "Animations.js" as Animations
import "Gaze.js" as Gaze
import "Paint.js" as Paint

// Omi canvas player for the voice effect.
//
// Draws one Omi kit mode on a Canvas, one colour (ink). `status` is the
// Omarchy Voice phase (idle / listening / thinking / speaking / error) plus
// the Omi-specific `warning` and `question`; `modeFor` maps it to a kit mode
// from app.json state_faces. While speaking, `mouth` opens the talking bar.
// `warning` plays an urgent red pulse; `question` plays the question mode.
// `voiceLevel` (0..1, from the PipeWire meter in Voice.qml) speeds up the
// listening bounce.
Item {
  id: root

  property string avatar: Kits.defaultAvatar
  readonly property var kit: Kits.kits[avatar] || Kits.kits[Kits.defaultAvatar]
  readonly property var app: Kits.apps[avatar] || Kits.apps[Kits.defaultAvatar]
  readonly property string characterName:
    String((root.app && root.app.name) || root.avatar || "Omi")

  // The output's device pixel ratio: Paint.js snaps every bar to whole
  // device pixels.
  readonly property real dpr: root.Window.window ? root.Window.window.devicePixelRatio : 1
  readonly property bool fullMotion:
    String(((root.app && root.app.capabilities) || {}).motion_styles
           || "position") === "full"
  readonly property bool talkingMouth: true   // Omi draws its own talking bar
  readonly property bool knockout:
    ((root.app && root.app.capabilities) || {}).knockout === true

  // The status → face vocabulary: phase maps to a kit mode via state_faces.
  property string status: "idle"
  property string overrideMode: ""
  readonly property string stateMode: Animations.modeFor(root.app.state_faces, status)
  readonly property string mode: overrideMode !== "" ? overrideMode : stateMode
  property string shownMode: ""

  // Muted listening has its own red mark.
  property bool muted: false
  readonly property color muteInk: "#e5484d"

  // Ambient music face while idle.
  property string media: ""
  property string musicMode: "party"

  // Motion: squash/stretch springs, travel speed.
  property string motionStyle: ""
  property real travel: 0
  property real travelX: 0
  property real travelY: 0
  property real travelMs: 0
  property real crt: 1

  // Ambient face chosen by open panels (settings).
  property string ambient: ""

  readonly property string effectiveMode: currentMode()

  // Ink: the host accent.
  property color ink: "#4eff91"

  // Thick frame for bar size, hide mouth for panels.
  property bool thickFrame: false
  property bool hideMouth: false

  // Squash/stretch springs.
  property real gooFactor: 0.014
  property real gooMax: 0.20
  property real squashX: 0.93
  property real squashY: 1.09
  property real stretchSpring: 1.3
  property real stretchDamping: 0.22

  // How wide the kit's view is drawn.
  property int viewPixels: 220

  // The talking mouth: 0 closed, 1 open.
  property real mouth: 0

  // Warning pulse: urgent red, faster when voiceLevel is high.
  property bool warning: false
  property int warningLoopsLeft: 0
  readonly property bool warningAllowed:
    warning && status === "idle" && !muted && ambient === ""

  // Question mode: shown when a screen question is in play.
  property bool question: false

  // Listening bounce: voiceLevel drives pulse speed/height while listening.
  property real voiceLevel: 0
  property int pulseLoopsLeft: 0
  readonly property bool pulseAllowed:
    status === "listening" && !muted && ambient === ""

  function stopPulse() {
    listenPulseLoop.stop()
    pulseListening = false
    pulseLoopsLeft = 0
  }

  property bool pulseListening: false

  function beginPulse() {
    if (!root.pulseAllowed || root.pulseListening) return
    root.pulseListening = true
    root.pulseLoopsLeft = 3
    applyMode("listening")
    // Faster bounce when the user's voice level is high.
    var baseMs = Animations.loopMs(root.kit, "listening")
    listenPulseLoop.interval = Math.max(200, baseMs * (1 - 0.5 * root.voiceLevel))
    listenPulseLoop.restart()
  }

  function stepPulse() {
    if (!root.pulseAllowed) {
      root.stopPulse()
      return
    }
    root.pulseLoopsLeft -= 1
    if (root.pulseLoopsLeft > 0) {
      listenPulseLoop.restart()
    } else {
      root.pulseListening = false
      root.pulseLoopsLeft = 0
      applyMode(root.currentMode())
    }
  }

  // Warning pulse: urgent red + bounce, loops while a confirmation is open.
  function stopWarning() {
    warningPulseLoop.stop()
    warningListening = false
    warningLoopsLeft = 0
    applyMode(root.currentMode())
  }

  property bool warningListening: false

  function beginWarning() {
    if (!root.warningAllowed || root.warningListening) return
    root.warningListening = true
    root.warningLoopsLeft = 0  // infinite until warning clears
    applyMode("warning")
    warningPulseLoop.interval = 600
    warningPulseLoop.restart()
  }

  function stepWarning() {
    if (!root.warningAllowed) {
      root.stopWarning()
      return
    }
    // Toggle bounce height on each tick for the warning pulse.
    root.warningBounce = !root.warningBounce
    warningPulseLoop.restart()
  }

  property bool warningBounce: false

  function currentMode() {
    if (overrideMode !== "") return overrideMode
    if (warning) return "warning"
    if (question) return "question"
    if (ambient === "settings") return Animations.modeFor(root.avatar, "idle")
    if (status === "sleeping") return "sleeping"
    if (media === "music" && status === "idle") return musicMode
    return Animations.modeFor(root.avatar, status)
  }

  // Squash/stretch spring behaviors.
  Behavior on stretchX { SpringAnimation { spring: root.stretchSpring; damping: root.stretchDamping; epsilon: 0.0005 } }
  Behavior on stretchY { SpringAnimation { spring: root.stretchSpring; damping: root.stretchDamping; epsilon: 0.0005 } }

  property real stretchX: 1
  property real stretchY: 1

  property bool hovered: false
  property real breath: 0

  SequentialAnimation {
    id: breathLoop
    running: root.hovered && root.fullMotion
    loops: Animation.Infinite
    NumberAnimation { target: root; property: "breath"; from: 0; to: 1; duration: 1500; easing.type: Easing.InOutSine }
    NumberAnimation { target: root; property: "breath"; from: 1; to: 0; duration: 1500; easing.type: Easing.InOutSine }
  }

  Timer {
    id: listenPulseStart
    interval: 3000
    running: root.pulseAllowed && !root.pulseListening
    onTriggered: root.beginPulse()
  }

  Timer {
    id: listenPulseLoop
    onTriggered: root.stepPulse()
  }

  Timer {
    id: warningPulseLoop
    interval: 600
    onTriggered: root.stepWarning()
  }

  // Talking mouth envelope (lip-sync while speaking).
  property var ttsValues: []
  property int ttsIndex: 0
  property real ttsStep: 40

  function playTts(values, duration) {
    ttsValues = values || [];
    ttsIndex = 0;
    ttsStep = values && values.length > 0 && duration > 0
      ? Math.max(20, (duration * 1000) / values.length)
      : 40;
    mouth = ttsValues.length > 0 ? ttsValues[0] : 0;
    ttsTimer.restart();
  }

  Timer {
    id: ttsTimer
    interval: root.ttsStep
    repeat: true
    onTriggered: {
      if (root.ttsIndex < root.ttsValues.length) {
        root.mouth = root.ttsValues[root.ttsIndex++];
      } else {
        root.mouth = 0;
        running = false;
      }
    }
  }

  Timer {
    id: squashTimer
    interval: 130
    onTriggered: {
      root.stretchX = 1;
      root.stretchY = 1;
    }
  }

  readonly property string label: Animations.label(root.app.state_faces, mode)

  QtObject {
    id: internal
    property var player: null
    property string paintedKey: ""
    property var frameRects: null
  }

  function paintKey(p, rects) {
    var L = Paint.layout(width, height, root.kit.view, root.kit.grid, root.dpr);
    var mouthAlpha = root.talkingMouth ? root.mouth.toFixed(2) : (0).toFixed(2);
    var key = [width, height, root.avatar, root.ink,
               root.fullMotion ? root.crt : 1, root.hideMouth, root.muted,
               root.shownMode, root.thickFrame,
               root.talkingMouth ? root.mouth.toFixed(2) : (0).toFixed(2),
               root.warning ? 1 : 0, root.question ? 1 : 0,
               mouthAlpha];
    for (let i = 0; i < rects.length; i++) {
      const r = rects[i];
      if (r.o <= 0.001 || r.w <= 0 || r.h <= 0) continue;
      const grow = root.thickFrame && r.role === "frame" ? 5 : 0;
      const d = Paint.rect(r, L, { sx: root.stretchX,
                                   sy: root.stretchY });
      if (d) key.push(r.role, d[0], d[1], d[2], d[3], r.o.toFixed(2));
    }
    return key.join(",");
  }

  function repaint() {
    internal.frameRects = null;
    internal.paintedKey = "";
    canvas.requestPaint();
  }

  function lookAt(dx, dy) {
    if (internal.player) internal.player.look(dx, dy);
  }

  // The pointer is global; the item is screen-local. `reach` is how far, in
  // pixels, gives the eyes their full tilt.
  function lookAtPoint(px, py, screenX, screenY, reach) {
    var v = Gaze.aim(px, py, screenX, screenY, x, y, width, height, reach);
    lookAt(v[0], v[1]);
  }

  function lookCenter() {
    lookAt(0, 0);
  }

  function cancelSpin() {
    if (!root.spinning) return;
    spinTimer.stop();
    root.spinning = false;
  }

  function applyMode(id) {
    if (!internal.player || !internal.player.modes[id]) return;
    internal.player.set(id);
    root.shownMode = id;
    root.repaint();
  }

  function buildPlayer() {
    if (internal.player && internal.player.destroy) internal.player.destroy()
    internal.player = null
    var kit = Kits.kits[root.avatar] || Kits.kits[Kits.defaultAvatar]
    if (!kit) return
    internal.player = new OmiPlayer.Omi(null, kit, {
      color: null,
      speed: 1,
      rest: 1,
      animate: root.animate,
      bodyMotion: root.bodyMotion,
      mode: root.effectiveMode
    });
    internal.player.look(0, 0);
    root.shownMode = root.effectiveMode;
    root.travelX = root.x;
    root.travelY = root.y;
    root.travelMs = Date.now();
    root.repaint();
  }

  property bool animate: true
  property bool bodyMotion: true

  Component.onCompleted: root.buildPlayer()

  onAvatarChanged: {
    root.buildPlayer()
    root.applyMode(root.currentMode())
  }

  onStatusChanged: { if (root.pulseListening) root.stopPulse(); applyMode(currentMode()) }
  onOverrideModeChanged: { if (root.pulseListening) root.stopPulse(); applyMode(currentMode()) }
  onMutedChanged: { applyMode(root.currentMode()) }
  onMediaChanged: { applyMode(currentMode()) }
  onMusicModeChanged: { applyMode(currentMode()) }
  onAmbientChanged: { applyMode(currentMode()) }
  onWarningChanged: {
    if (root.warning) root.beginWarning(); else root.stopWarning()
    applyMode(currentMode())
  }
  onQuestionChanged: { applyMode(currentMode()) }
  onAnimateChanged: {
    if (internal.player) internal.player.animate = animate;
    root.repaint();
  }
  onBodyMotionChanged: {
    if (internal.player) internal.player.bodyMotion = bodyMotion;
    root.repaint();
  }

  // The kit has no mouth pieces, so Omi's talking bar is drawn here under the
  // eyes, opened by the audio envelope while speaking.
  property bool mouthHover: false
  property real hoverPulse: 0

  Canvas {
    id: canvas
    anchors.fill: parent
    antialiasing: false
    renderTarget: Canvas.FramebufferObject

    onPaint: {
      var ctx = getContext("2d");
      ctx.clearRect(0, 0, width, height);
      var p = internal.player;
      if (!p) return;

      var L = Paint.layout(width, height, root.kit.view, root.kit.grid, root.dpr);
      var s = L.s, ox = L.ox, oy = L.oy, px = L.px, py = L.py;
      var sx = root.stretchX;
      var sy = root.stretchY * (1 + (root.fullMotion ? 0.014 * root.breath : 0));
      var crtOn = root.fullMotion && root.crt < 0.999;
      if (crtOn) {
        var ccx = width / 2;
        var ccy = py + (150 * s + oy - py) * sy;
        ctx.save();
        ctx.translate(ccx, ccy);
        ctx.scale(1, Math.max(0.02, root.crt));
        ctx.translate(-ccx, -ccy);
      }

      ctx.fillStyle = root.ink;
      var rects = internal.frameRects || p.rects();
      internal.frameRects = null;

      // Warning: urgent red overrides ink.
      if (root.warning) {
        ctx.fillStyle = root.muteInk;
        ctx.globalAlpha = 0.6 + 0.4 * (root.warningBounce ? 1 : 0);
      }

      for (var i = 0; i < rects.length; i++) {
        var r = rects[i];
        if (r.o <= 0.001 || r.w <= 0 || r.h <= 0) continue;
        if (root.hideMouth && r.role === "mouth") continue;
        var grow = root.thickFrame && r.role === "frame" ? 5 : 0;
        var d = Paint.rect(r, L, { sx: sx, sy: sy, grow: grow });
        if (!d) continue;
        var x0 = d[0], y0 = d[1], x1 = d[2], y1 = d[3];
        ctx.globalAlpha = root.warning ? Math.min(1, 0.6 + 0.4 * (root.warningBounce ? 1 : 0)) : Math.min(1, r.o);
        if (Paint.isHole(r.role)) {
          ctx.globalCompositeOperation = "destination-out";
          ctx.fillRect(x0, y0, x1 - x0, y1 - y0);
          ctx.globalCompositeOperation = "source-over";
        } else {
          ctx.fillRect(x0, y0, x1 - x0, y1 - y0);
        }
      }
      ctx.globalAlpha = 1;
      ctx.fillStyle = root.ink;
      if (crtOn) ctx.restore();

      // Talking mouth bar under the eyes.
      var ma = (root.app && root.app.anchors && root.app.anchors.mouth)
        || [124, 200, 176, 220];
      var mouthY0 = Math.round(py + (ma[1] * s + oy - py) * sy);
      var mouthY1 = Math.round(py + (ma[3] * s + oy - py) * sy);
      var mouthSpan = Math.min(24, Math.max(0, mouthY1 - mouthY0));
      if (root.talkingMouth && root.mouth > 0.01) {
        var mx0 = Math.round(px + (ma[0] * s + ox - px) * sx);
        var mx1 = Math.round(px + (ma[2] * s + ox - px) * sx);
        var open = 4 + (mouthSpan - 4) * root.mouth;
        var my0 = mouthY1 - open;
        if (mx1 > mx0) ctx.fillRect(mx0, my0, mx1 - mx0, mouthY1 - my0);
      } else if (root.talkingMouth && root.mouthHover) {
        var hx0 = Math.round(px + (ma[0] * s + ox - px) * sx);
        var hx1 = Math.round(px + (ma[2] * s + ox - px) * sx);
        var hoverOpen = 4 + 6 * root.hoverPulse;
        if (hx1 > hx0) ctx.fillRect(hx0, mouthY1 - hoverOpen, hx1 - hx0, hoverOpen);
      }

      // Question mark overlay when a screen question is active.
      if (root.question) {
        ctx.fillStyle = root.ink;
        ctx.globalAlpha = 1;
        var qx = px + (150 * s + ox - px) * sx;
        var qy = py + (150 * s + oy - py) * sy;
        var qr = 14 * s;
        ctx.beginPath();
        ctx.arc(qx, qy, qr, 0.2 * Math.PI, 0.8 * Math.PI);
        ctx.lineWidth = Math.max(2, 3 * s);
        ctx.stroke();
        ctx.beginPath();
        ctx.moveTo(qx - 2 * s, qy + qr * 0.6);
        ctx.lineTo(qx + 2 * s, qy + qr * 0.6);
        ctx.stroke();
      }

      ctx.globalAlpha = 1;
    }
  }

  // Frame clock: repaints when the mode/travel/mouth changes.
  FrameAnimation {
    running: root.visible && root.Window.window !== null && root.Window.window.visible
    onRunningChanged: root.repaint()
    property int tick: 0
    onTriggered: {
      if (root.width <= 32 || root.status === "sleeping") {
        tick = (tick + 1) % 3
        if (tick !== 0) return
      }
      var now = Date.now();
      var dt = root.travelMs > 0 ? Math.max(1, now - root.travelMs) : 16;
      root.travelMs = now;
      var vx = (root.x - root.travelX) / dt;
      var vy = (root.y - root.travelY) / dt;
      root.travelX = root.x;
      root.travelY = root.y;
      var speed = Math.sqrt(vx * vx + vy * vy) * 1000;
      var want = Math.min(1, speed / 500);
      root.travel += (want - root.travel) * Math.min(1, dt / 70);
      // Voice-driven stretch while listening: louder voice = bigger squash.
      if (root.status === "listening" && root.voiceLevel > 0.01) {
        root.stretchX = 1 + 0.10 * root.voiceLevel;
        root.stretchY = 1 - 0.05 * root.voiceLevel;
      }
      var p = internal.player;
      if (!p) return;
      p.frame(Date.now());
      var rects = p.rects();
      var key = root.paintKey(p, rects);
      if (key !== "" && key === internal.paintedKey) return;
      internal.paintedKey = key;
      internal.frameRects = rects;
      canvas.requestPaint();
    }
  }
}
