// Omarchy Voice Effect · Omi
//
// Omi desktop companion seated bottom-right as the voice HUD. Reads the
// shared hud (Voice.qml) for phase, voice level, caption, confirmation and
// command, and maps each phase to an Omi animation. While listening, the
// bounce is driven by the PipeWire voice level from hud.
//
// Design maps omikomorebi's plugin: Omi's ink is the plugin's Omarchy preset
// green, the bubble uses background/accent/foreground like the plugin with
// its placement rules, and the eyes follow the global pointer.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.plugins.voice.effects
import "BubbleLayout.js" as BubbleLayout

Item {
  id: effect

  property var hud: null
  readonly property Item stopHitArea: stopHitArea

  readonly property bool opened: hud ? hud.opened : false
  readonly property real presence: hud ? hud.presence : 0
  readonly property bool hasCaption: hud ? hud.hasCaption : false
  readonly property bool captionIsReply: hud ? hud.captionIsReply : false
  readonly property int bgTasks: hud ? hud.bgTasks : 0
  readonly property string label: hud ? hud.label : ""
  readonly property string taskTag: hud ? hud.taskTag : ""
  readonly property string caption: hud ? hud.caption : ""
  readonly property color phaseColor: hud ? hud.phaseColor : Commons.Color.accent
  // omikomorebi's "Omarchy" ink preset; the plugin default is not the theme
  // accent.
  readonly property color ink: "#9ece6a"
  readonly property color mist: hud ? hud.mist : Commons.Color.background

  readonly property real voiceLevel: hud ? hud.voiceLevel : 0
  readonly property string confirmation: hud ? hud.confirmation : ""
  readonly property string command: hud ? hud.command : ""

  readonly property int omiSize: 160
  readonly property real tracking: Style.spaceReal(1.2)

  // Local phase label: matches halo/ribbons without i18n dependency.
  readonly property string omiLabel: {
    if (!hud) return ""
    if (hud.phase === "listening") return "Listening"
    if (hud.phase === "thinking") return "Thinking"
    if (hud.phase === "speaking") return "Speaking"
    if (hud.phase === "error") return "Voice Error"
    return "Idle"
  }

  // Map the hud phase to Omi's status.
  readonly property string omiStatus: {
    if (!hud) return "idle"
    if (hud.phase === "listening") return "listening"
    if (hud.phase === "thinking") return "thinking"
    if (hud.phase === "speaking") return "speaking"
    if (hud.phase === "error") return "error"
    return "idle"
  }

  // A destructive confirmation shows the warning animation.
  readonly property bool omiWarning: hud ? hud.confirmation !== "" : false

  // A screen question shows the question animation while the engine waits
  // for the user's answer about the screen.
  readonly property bool omiQuestion: hud ? (hud.phase === "listening" && hud.caption !== "" && hud.confirmation === "") : false

  function aimGaze(px, py) {
    var win = effect.Window.window
    var screen = win ? win.screen : null
    var sx = screen ? screen.x : 0
    var sy = screen ? screen.y : 0
    omi.lookAtPoint(px, py, sx, sy, Math.max(240, effect.omiSize * 1.4))
  }

  onOpenedChanged: {
    if (effect.opened) {
      gazeTimer.restart()
    } else {
      gazeTimer.stop()
      omi.lookCenter()
    }
  }

  Connections {
    target: effect.hud
    function onRepaintRequested() {
      omi.repaint()
    }
  }

  // The global pointer feeds the eyes, the same 4 Hz cadence the plugin
  // daemon uses. Only polled while the HUD is open.
  Process {
    id: cursorProcess
    command: ["hyprctl", "cursorpos"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var raw = String(text || "").trim()
        var match = raw.match(/(-?\d+)\s*,\s*(-?\d+)/)
        if (match) effect.aimGaze(parseInt(match[1], 10), parseInt(match[2], 10))
      }
    }
  }

  Timer {
    id: gazeTimer
    interval: 250
    repeat: true
    triggeredOnStart: true
    running: effect.opened
    onTriggered: {
      if (!cursorProcess.running) cursorProcess.running = true
    }
  }

  Item {
    id: stage
    anchors.fill: parent
    opacity: effect.presence

    // ── Omi ────────────────────────────────────────────────────────────────
    OmiAvatar {
      id: omi
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.rightMargin: 8
      anchors.bottomMargin: 8
      width: effect.omiSize
      height: effect.omiSize
      status: effect.omiStatus
      voiceLevel: effect.voiceLevel
      warning: effect.omiWarning
      question: effect.omiQuestion
      ink: effect.ink
      animate: effect.opened && !Commons.Style.reduceMotion
    }

    // ── Bubble (phase label, plugin design and placement) ─────────────────
    Rectangle {
      id: bubbleBg
      visible: effect.opened && effect.omiLabel !== "" && effect.omiLabel !== "Idle"
      opacity: effect.presence
      width: Math.min(effect.omiSize - 16, Math.max(64, bubbleText.implicitWidth + 28))
      height: bubbleText.implicitHeight + 20
      readonly property var placement: BubbleLayout.place(
        { x: omi.x, y: omi.y, w: omi.width, h: omi.height },
        { w: stage.width, h: stage.height },
        { w: width, h: height },
        { gap: 10, edge: 8, topEdge: 60, avoid: [] })
      x: placement.x
      y: placement.y
      radius: 10
      color: Commons.Color.background
      border.width: 1
      border.color: Commons.Color.accent
      Behavior on opacity {
        NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic }
      }
    }

    Text {
      id: bubbleText
      textFormat: Text.PlainText
      text: effect.omiLabel
      anchors.centerIn: bubbleBg
      width: Math.min(bubbleBg.width - 28, implicitWidth)
      wrapMode: Text.WordWrap
      color: Commons.Color.foreground
      font.family: Commons.Style.fontFamily
      font.pixelSize: Commons.Style.fontPx(12 / 12)
      opacity: effect.presence
      Behavior on opacity {
        NumberAnimation { duration: Style.duration(200); easing.type: Easing.OutCubic }
      }
    }

    // ── Stop ───────────────────────────────────────────────────────────────
    Item {
      id: stopHitArea
      anchors.horizontalCenter: omi.horizontalCenter
      anchors.verticalCenter: omi.verticalCenter
      width: Style.space(20)
      height: Style.space(20)

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Util.alpha(effect.ink, 0.14)
        opacity: stopMouse.containsMouse ? 1 : 0
      }

      Text {
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: "×"
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        color: stopMouse.containsMouse ? effect.ink : Util.alpha(effect.ink, 0.6)
        style: Text.Outline
        styleColor: Util.alpha(effect.mist, 0.4)
      }

      MouseArea {
        id: stopMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Quickshell.execDetached(["omarchy-voice", "stop"])
      }
    }
  }
}
