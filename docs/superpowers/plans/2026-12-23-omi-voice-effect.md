# Omi Voice Effect Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Omi as a built-in Omarchy Voice HUD effect: Omarchy Voice's engine owns audio/STT/TTS/brains/tools and writes `state.json`; Omi is a Quickshell effect loaded via `voice.json` (`effect: "omi"`) that reads `state.json`, seats itself bottom-right, maps `phase` to Omi animations, drives the listening bounce from PipeWire voice level, and reacts to destructive confirmations and screen questions.

**Architecture:** Approach A — visual layer only. No engine rewrite. Omarchy Voice's `ShellOverlayBridge` already writes `state.json` (§5.1 contract). Omi is a consumer: a new effect under `shell/plugins/voice/effects/omi/` registered in `VoiceModel.js` BUILTIN_EFFECTS, loaded by `Voice.qml`'s `effectLoader`. Omi reads the `hud` (Voice.qml) for phase, voiceLevel, caption, confirmation, command. Kit data (kit.json, app.json) copied as-is (no generation) from omikomorebi's `vendor/avatars/omi/`, with `app.json` `state_faces` extended for `warning`/`question`.

**Tech Stack:** QML (Qt 6), Quickshell, Quickshell.Services.Pipewire (voiceLevel metering already in Voice.qml), Canvas 2D for Omi rendering, JavaScript for animation logic.

**Spec:** `/home/kleman/Work/omikomorebi/docs/omarchy-voice-architecture.md` (§3.2, §3.5, §3.6, §3.7, §3.8, §4.4, §5.1) + `docs/analyse.md` (user's first-try list). Reference implementation: `/home/kleman/Work/omikomorebi/` (Omi kit + avatar QML patterns).

## Global Constraints

- No build step — kit data copied ready to use (`kit.json`, `app.json`, `LICENSE`, `README.md`, `SOURCE.md`).
- Omi only (Ghostmi later).
- Effect registered like other built-ins (`halo`, `ribbons`) in `VoiceModel.js` `BUILTIN_EFFECTS`.
- Qt 6 `qmllint` must pass with no new warnings (baseline measured on Omarchy 4.6).
- `voice.json` default `effect` remains `halo`; `effect: "omi"` is opt-in via `omarchy voice effect omi` or `voice.json`.
- Invalid effect name falls back to `halo` (existing `normalizeEffectName` behavior).
- omikomorebi repo stays untouched (read-only source of kit data).
- PipeWire voiceLevel metering is reused from `Voice.qml` (not reimplemented).

## Review Focus

These are the input classes / failure modes the spec implies that no task's tests directly exercise; each gets a test pinned to the owning task:

1. **Missing/unreadable `state.json`** — effect must not crash; `hud` is null → effect draws nothing / stays idle. (Task 3)
2. **Effect name `omi` not in `voice.json`** — `omarchy voice effect omi` sets override; `voice.json` `effect: "omi"` persists; invalid name falls back to `halo`. (Task 1)
3. **PipeWire microphone absent while listening** — `hud.microphone` is null, `hud.voiceLevel` stays 0; Omi's listening animation still plays but without bounce. (Task 6)
4. **Destructive confirmation with `confirmation`/`command` set** — Omi plays warning animation (urgent red + pulse) and bubble shows redacted `command`; when cleared, returns to idle. (Task 7)
5. **Screen question (`see_screen` active)** — Omi plays question animation + bubble text. (Task 8)

---

## File Structure

### Create

- `shell/plugins/voice/effects/omi/qmldir` — registers Omi-specific QML types (OmiAvatar) in the `qs.plugins.voice.effects.omi` module if Omi.qml imports them; otherwise documents the folder.
- `shell/plugins/voice/effects/omi/Omi.qml` — the effect component: bottom-right HUD, reads `hud`, maps phase→mode, shows bubble, drives listening bounce from `hud.voiceLevel`, plays warning/question animations.
- `shell/plugins/voice/effects/omi/OmiAvatar.qml` — Canvas player: draws Omi kit modes (idle/listening/thinking/speaking/warning/question), mouth envelope, squash/stretch, warning pulse, question animation.
- `shell/plugins/voice/effects/omi/Animations.js` — `modeFor(avatar, phase)` phase→mode map, `loopMs()`, `hold()`; extends omikomorebi's map with `warning`/`question`.
- `shell/plugins/voice/effects/omi/Paint.js` — kit→pixel device-pixel mapping (ported from omikomorebi).
- `shell/plugins/voice/effects/omi/Face.js` — mouth/diamond state table (minimal; Omi draws its own talking bar).
- `shell/plugins/voice/effects/omi/Gaze.js` — pointer→gaze vector (ported; used if eyes follow).
- `shell/plugins/voice/effects/omi/kit.json` — copied from omikomorebi `vendor/avatars/omi/kit.json`.
- `shell/plugins/voice/effects/omi/app.json` — copied from omikomorebi `vendor/avatars/omi/app.json`, `state_faces` extended with `warning`/`question`.
- `shell/plugins/voice/effects/omi/LICENSE`, `README.md`, `SOURCE.md` — copied provenance.

### Modify

- `shell/plugins/voice/VoiceModel.js` — add `omi: "effects/omi/Omi.qml"` to `BUILTIN_EFFECTS`.
- `shell/plugins/voice/Voice.qml` — expose `confirmation`/`command`/`directory` to effects (already on root, verify effect can read via `hud`); no structural change needed if `hud: root` passes them through.
- `shell/plugins/voice/effects/qmldir` — optionally register `OmiAvatar` type if imported by name.

### Test

- `qmllint` on all new/modified QML/JS files (no new warnings vs baseline).
- Live: `omarchy voice effect omi` + `omarchy voice start` → Omi bottom-right, idle animation, phase-driven face changes.

---

## Tasks

### Task 1: Register Omi as a built-in effect in VoiceModel.js

**Files:**
- Modify: `shell/plugins/voice/VoiceModel.js`

**Interfaces:**
- Consumes: `BUILTIN_EFFECTS` object (existing), `normalizeEffectName` (existing).
- Produces: `BUILTIN_EFFECTS.omi = "effects/omi/Omi.qml"` so `effectSource("omi", …)` resolves to the Omi effect QML.

- [ ] **Step 1: Add `omi` to `BUILTIN_EFFECTS`**

```js
var BUILTIN_EFFECTS = {
  halo: "effects/HaloEffect.qml",
  ribbons: "effects/RibbonsEffect.qml",
  omi: "effects/omi/Omi.qml"
}
```

- [ ] **Step 2: Verify `effectSource("omi", dir)` returns `effects/omi/Omi.qml`**

Run: `qmllint shell/plugins/voice/VoiceModel.js` (JS is linted as part of QML documents that import it; Voice.qml imports VoiceModel.js).
Expected: no qmllint errors; `effectSource` resolves `omi` to the new path.

- [ ] **Step 3: Commit**

```bash
git add shell/plugins/voice/VoiceModel.js
git commit -m "voice: register omi as a built-in effect"
```

---

### Task 2: Copy Omi kit data into `effects/omi/`

**Files:**
- Create: `shell/plugins/voice/effects/omi/kit.json`
- Create: `shell/plugins/voice/effects/omi/app.json`
- Create: `shell/plugins/voice/effects/omi/LICENSE`
- Create: `shell/plugins/voice/effects/omi/README.md`
- Create: `shell/plugins/voice/effects/omi/SOURCE.md`

**Interfaces:**
- Consumes: omikomorebi `vendor/avatars/omi/kit.json` and `app.json` (read-only reference).
- Produces: kit data ready for Omi.qml to read at runtime.

- [ ] **Step 1: Copy kit.json verbatim**

Copy `/home/kleman/Work/omikomorebi/vendor/avatars/omi/kit.json` → `shell/plugins/voice/effects/omi/kit.json` (no edits; it's pure `omi-kit` v1 design data).

- [ ] **Step 2: Copy app.json and extend `state_faces`**

Copy `app.json`, then add to `state_faces`:
```
"warning": "warning",
"question": "question"
```
keeping existing `idle`, `listening`, `thinking`, `speaking`, `error`, `sleeping`.

- [ ] **Step 3: Copy provenance files**

Copy `LICENSE`, `README.md`, `SOURCE.md` verbatim.

- [ ] **Step 4: Verify JSON parses**

Run: `python3 -c "import json; json.load(open('shell/plugins/voice/effects/omi/kit.json')); json.load(open('shell/plugins/voice/effects/omi/app.json'))"`
Expected: no error.

- [ ] **Step 5: Commit**

```bash
git add shell/plugins/voice/effects/omi/
git commit -m "voice: copy Omi kit data into effects/omi"
```

---

### Task 3: Create Omi.qml effect skeleton

**Files:**
- Create: `shell/plugins/voice/effects/omi/Omi.qml`

**Interfaces:**
- Consumes: `hud` (Voice.qml root, passed via `effectLoader.setSource(..., { hud: root })`): `hud.listening`/`hud.thinking`/`hud.speaking`/`hud.resting` (real 0-1), `hud.voiceLevel`, `hud.caption`, `hud.label`, `hud.bgTasks`, `hud.phaseColor`, `hud.ink`, `hud.mist`, `hud.clock`/`hud.turn`, `hud.repaintRequested()`, `hud.stopHitArea`, `hud.confirmation`, `hud.command`, `hud.directory`.
- Produces: an `Item` anchored bottom-right that loads `OmiAvatar` and drives it from `hud`.

- [ ] **Step 1: Write Omi.qml skeleton**

Modelled on HaloEffect.qml/RibbonsEffect.qml structure:
- `Item { id: effect; property var hud: null; ... }`
- `anchors.right: parent.right; anchors.bottom: parent.bottom` (bottom-right HUD)
- Exposes `phase`, `voiceLevel`, `confirmation`, `command` derived from `hud`.
- Contains `OmiAvatar { ... }` (stub in Task 4; here just declare it with bindings).
- `Connections { target: effect.hud; function onRepaintRequested() { avatar.repaint() } }`

- [ ] **Step 2: Verify effect loads without QML errors**

Run: `qmllint shell/plugins/voice/effects/omi/Omi.qml`
Expected: no errors. (OmiAvatar import resolves in Task 4; for now a placeholder type is acceptable if qmldir registers it, or use a fallback Rectangle.)

- [ ] **Step 3: Commit**

```bash
git add shell/plugins/voice/effects/omi/Omi.qml
git commit -m "voice: add Omi effect skeleton"
```

---

### Task 4: Create OmiAvatar.qml canvas player

**Files:**
- Create: `shell/plugins/voice/effects/omi/OmiAvatar.qml`

**Interfaces:**
- Consumes: `status` (phase string: idle/listening/thinking/speaking/warning/question), `voiceLevel` (real 0-1), `warning` (bool), `question` (bool), `mouth` (real 0-1 envelope), `ink` (color), `muted` (bool).
- Produces: Canvas-rendered Omi face from kit modes, with mouth bar, squash/stretch, warning pulse, question animation.

- [ ] **Step 1: Port OmiAvatar.qml structure from omikomorebi**

Adapt `qml/plugins/avatar/OmiAvatar.qml` to run as an effect (no full-screen overlay, no drag/resize/gesture handling). Keep: Canvas paint, `Paint.layout`, kit `modes`, `stateMode` via `Animations.modeFor`, talking mouth bar, `applyMode`, `buildPlayer`.

- [ ] **Step 2: Add warning and question modes**

- `warning`: urgent red (`#e5484d`) override mode + pulse loop (port from omikomorebi's `beginPulse`/`stepPulse` and `RecBtn` recording ring).
- `question`: question animation (portable from omikomorebi's idle/pulse or a new mode).

- [ ] **Step 3: Verify Canvas paints without errors**

Run: `qmllint shell/plugins/voice/effects/omi/OmiAvatar.qml`
Expected: no errors; `Paint.js`/`Animations.js` imports resolve (Tasks 5, 6).

- [ ] **Step 4: Commit**

```bash
git add shell/plugins/voice/effects/omi/OmiAvatar.qml
git commit -m "voice: add OmiAvatar canvas player"
```

---

### Task 5: Create Animations.js phase→mode map

**Files:**
- Create: `shell/plugins/voice/effects/omi/Animations.js`

**Interfaces:**
- Consumes: `Kits.kits[avatar]` (kit modes), `Kits.apps[avatar].state_faces` (phase→mode map).
- Produces: `modeFor(avatar, phase)`, `loopMs(avatar, id)`, `hold(avatar, id)`.

- [ ] **Step 1: Port Animations.js from omikomorebi**

Adapt `qml/plugins/avatar/Animations.js`: `modeFor` maps `idle/listening/thinking/speaking/error` → kit modes; add `warning` → `warning`, `question` → `question` from extended `state_faces`.

- [ ] **Step 2: Verify `modeFor("omi", "warning")` returns `"warning"`**

Run: `qmllint shell/plugins/voice/effects/omi/Animations.js` (via a QML document that imports it).
Expected: no errors; map includes `warning`/`question`.

- [ ] **Step 3: Commit**

```bash
git add shell/plugins/voice/effects/omi/Animations.js
git commit -m "voice: add Omi Animations.js phase→mode map"
```

---

### Task 6: Create Paint.js + Face.js + Gaze.js

**Files:**
- Create: `shell/plugins/voice/effects/omi/Paint.js`
- Create: `shell/plugins/voice/effects/omi/Face.js`
- Create: `shell/plugins/voice/effects/omi/Gaze.js`

**Interfaces:**
- `Paint.js`: `Paint.layout(width, height, view, grid, dpr)` → `{s, ox, oy, px, py}`; `Paint.rect(r, L, opts)` → snapped device box.
- `Face.js`: `hideMouth`, `showDiamond` state booleans.
- `Gaze.js`: `Gaze.aim(px, py, screenX, screenY, x, y, w, h, reach)` → `[dx, dy]`.

- [ ] **Step 1: Port Paint.js, Face.js, Gaze.js from omikomorebi**

Copy/adapt `qml/plugins/avatar/Paint.js`, `Face.js`, `Gaze.js` with minimal changes (they are pure functions; mostly verbatim).

- [ ] **Step 2: Verify all three lint clean**

Run: `qmllint` on a QML document importing each.
Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add shell/plugins/voice/effects/omi/Paint.js shell/plugins/voice/effects/omi/Face.js shell/plugins/voice/effects/omi/Gaze.js
git commit -m "voice: add Omi Paint/Face/Gaze helpers"
```

---

### Task 7: Wire PipeWire voiceLevel into Omi listening bounce

**Files:**
- Modify: `shell/plugins/voice/effects/omi/Omi.qml`
- Modify: `shell/plugins/voice/effects/omi/OmiAvatar.qml` (if bounce needs avatar-level changes)

**Interfaces:**
- Consumes: `hud.voiceLevel` (real 0-1, from Voice.qml PipeWire metering, listening only), `hud.listening` (real 0-1).
- Produces: Omi's listening animation bounces faster/higher when `voiceLevel` is above the noise floor.

- [ ] **Step 1: Bind `voiceLevel` from `hud` into Omi.qml**

`property real voiceLevel: hud ? hud.voiceLevel : 0` passed to `OmiAvatar`.

- [ ] **Step 2: Drive listening bounce from `voiceLevel` in OmiAvatar**

While `status === "listening"`: increase bounce speed/height proportional to `voiceLevel` (e.g., pulse interval shortens, stretch amplitude grows). No change while speaking (`hud.listening === 0`).

- [ ] **Step 3: Verify no crash when microphone absent**

Run live: `omarchy voice effect omi` + `omarchy voice start` with no mic → Omi shows listening animation, `voiceLevel` stays 0, no crash.
Expected: stable, no QML runtime errors.

- [ ] **Step 4: Commit**

```bash
git add shell/plugins/voice/effects/omi/Omi.qml shell/plugins/voice/effects/omi/OmiAvatar.qml
git commit -m "voice: drive Omi listening bounce from PipeWire voice level"
```

---

### Task 8: Add destructive warning + screen-question reactions

**Files:**
- Modify: `shell/plugins/voice/effects/omi/Omi.qml`
- Modify: `shell/plugins/voice/effects/omi/OmiAvatar.qml`

**Interfaces:**
- Consumes: `hud.confirmation` (string), `hud.command` (string, redacted), `hud.directory` (string), `hud.caption` (string).
- Produces: when `confirmation` non-empty → warning animation + bubble with redacted `command`; when screen-question active → question animation + bubble.

- [ ] **Step 1: Map `confirmation` → warning state in Omi.qml**

`property bool warning: hud && hud.confirmation !== ""` passed to OmiAvatar; bubble text = `hud.command` (redacted by engine already).

- [ ] **Step 2: Map screen-question → question state**

`property bool question: <screen-question flag>`; OmiAvatar plays `question` animation; bubble shows caption.

- [ ] **Step 3: Verify warning clears → idle**

Run live: trigger a destructive command → Omi shows urgent red + pulse, bubble shows command; confirm/cancel → returns to idle.
Expected: warning appears/disappears with `confirmation` field.

- [ ] **Step 4: Commit**

```bash
git add shell/plugins/voice/effects/omi/Omi.qml shell/plugins/voice/effects/omi/OmiAvatar.qml
git commit -m "voice: add destructive warning and screen-question reactions"
```

---

### Task 9: qmllint gate + live verification

**Files:**
- Test: `shell/plugins/voice/effects/omi/` (all new QML/JS)
- Test: `shell/plugins/voice/Voice.qml`, `VoiceModel.js`

**Interfaces:**
- Consumes: all of the above.
- Produces: clean `qmllint` report (no new warnings vs baseline) + successful live session.

- [ ] **Step 1: Run qmllint on all voice plugin QML/JS**

Run: `/usr/lib/qt6/bin/qmllint shell/plugins/voice/Voice.qml shell/plugins/voice/effects/omi/Omi.qml ...` (compare against `tools/qml/qmllint-baseline.json` if present).
Expected: no new warnings.

- [ ] **Step 2: Live test — effect loads and cycles phases**

Run: `omarchy voice effect omi` then `omarchy voice start`.
Expected: Omi appears bottom-right, idle animation; speaking → idle; listening → listening with voice-driven bounce.

- [ ] **Step 3: Commit**

```bash
git add -A
git commit -m "voice: qmllint gate and live verification for Omi effect"
```

---

## Self-Review

1. **Spec coverage:** §3.2 phase→animation (Tasks 3, 5, 9); §3.5 computer-use visual feedback (not in Omi scope — engine-side; Omi renders caption via `hud.caption`); §3.6 destructive warning (Task 8); §3.7 Omi effect via `voice.json` (Tasks 1, 9); §3.8 PipeWire metering → bounce (Task 6), lock-screen close (already in Voice.qml), state→HUD mapping (Task 3); §4.4 screen question (Task 8); §5.1 contract (Omi reads `state.json` via `hud`, no writes — Task 3). Gaps: none for the visual layer.

2. **Step scan:** Each step produces exactly one checkable thing (one file change, one lint run, one live behavior). No step carries more than that.

3. **Type consistency:** `hud` properties (`listening`, `thinking`, `speaking`, `voiceLevel`, `confirmation`, `command`, `caption`) match Voice.qml declarations. `modeFor` returns mode ids matching `app.json` `state_faces` values.

4. **Review Focus:** all 5 items pinned to Tasks 1, 3, 6, 7, 8 respectively.

5. **Proportion:** plan is concise relative to spec; code bodies replaced with signatures/test assertions except where the spec fixes exact copy (BUILTIN_EFFECTS entry, app.json state_faces additions).

---

## Execution Handoff

Plan complete and saved to `docs/superpowers/plans/2026-12-23-omi-voice-effect.md`. Please review the plan. Does it capture what you want?

**Which execution approach should we use?**

- **Subagent-driven** - A fresh subagent implements each task and a fresh reviewer checks it before the next one starts, then a whole-branch review at the end. Most thorough; costs a fresh context per task and per review.
- **Native** - I implement every task myself in this session, then one fresh reviewer on the most capable model checks the whole branch. Cheapest and fastest; no independent review until the end.

For this plan I recommend **Native**, because the tasks are tightly coupled through the `hud` interface and `modeFor` map (interface consistency matters more than independent review), there are only 9 tasks, and a shipped mistake in QML is caught immediately by `qmllint` + live testing.
