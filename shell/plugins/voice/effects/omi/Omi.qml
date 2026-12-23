// Omarchy Voice Effect · Omi
//
// Omi desktop companion seated bottom-right as the voice HUD. Reads the
// shared hud (Voice.qml) for phase, voice level, caption, confirmation and
// command, and maps each phase to an Omi animation. While listening, the
// bounce is driven by the PipeWire voice level from hud.
//
// OmiAvatar is the canvas player (created in a follow-up task). Until then a
// placeholder Rectangle marks the effect's slot so the effect loads and the
// hud binding works end to end.
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons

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
  readonly property color ink: hud ? hud.ink : Commons.Color.popups.text
  readonly property color mist: hud ? hud.mist : Commons.Color.background

  readonly property real voiceLevel: hud ? hud.voiceLevel : 0
  readonly property string confirmation: hud ? hud.confirmation : ""
  readonly property string command: hud ? hud.command : ""

  readonly property int omiSize: Style.space(240)
  readonly property real tracking: Style.spaceReal(1.2)
  readonly property real stageScale: 0.96 + 0.04 * effect.presence

  Connections {
    target: effect.hud
    function onRepaintRequested() {
      placeholder.requestPaint()
    }
  }

  Item {
    id: stage
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.rightMargin: Style.space(10)
    anchors.bottomMargin: Style.space(8)
    width: Math.min(parent.width - Style.space(20), Style.space(410))
    height: Style.space(148)
    opacity: effect.presence
    transform: Scale {
      origin.x: parent.width / 2
      origin.y: parent.height / 2
      xScale: effect.stageScale
      yScale: effect.stageScale
    }

    // ── Placeholder (replaced by OmiAvatar) ────────────────────────────────
    Canvas {
      id: placeholder
      anchors.centerIn: parent
      width: effect.omiSize
      height: effect.omiSize
      antialiasing: false
      renderTarget: Canvas.FramebufferObject
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        ctx.fillStyle = effect.phaseColor
        ctx.globalAlpha = effect.opened ? 1 : 0
        ctx.fillRect(0, 0, width, height)
      }
    }

    // ── Stop ───────────────────────────────────────────────────────────────
    Item {
      id: stopHitArea
      anchors.horizontalCenter: placeholder.horizontalCenter
      anchors.verticalCenter: placeholder.verticalCenter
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
