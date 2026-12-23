# Omi kit provenance

- Upstream kit: <https://github.com/tahayvr/omi>
- Commit: `7685f92a17e8db23460782351bb9f4a84f6fe007` (2026-10-17)
- Copied verbatim from omikomorebi's `vendor/avatars/omi/` and
  `vendor/avatars/lib/`: `kit.json`, `omi.js`, `kits.js`, `README.md`,
  `LICENSE` (from the omikomorebi repository root's `vendor/avatars/omi/`
  copy of the upstream license).
- Modified for this effect: `app.json` adds `"warning": "warning"` to
  `state_faces` so destructive confirmations use the kit's warning face;
  every other entry matches the upstream kit.
- Ported from the omikomorebi plugin:
  - `BubbleLayout.js` — copied from `qml/plugins/BubbleLayout.js`, used
    unmodified for bubble placement.
  - `Face.js`, `Gaze.js`, `Paint.js` — copied from `qml/plugins/avatar/`.
  - `OmiAvatar.qml` — adapted from `qml/plugins/avatar/OmiAvatar.qml`
    for the Omarchy Voice HUD (`status`/`warning`/`voiceLevel` inputs,
    no plugin menu/drag/TTS; ink from the effect, not the theme).
  - `Animations.js` — the phase table/loop helpers used by `OmiAvatar`,
    with the fake screen-question mode removed; the kit has no
    `question` mode.
  - `Omi.qml` — new Quickshell effect wrapper (bubble, cursor gaze,
    stop button) matching the plugin's geometry and `#9ece6a` ink.
  - `qmldir` — `OmiAvatar` is registered in the parent
    `shell/plugins/voice/effects/qmldir`, so no per-effect `qmldir` is
    shipped.

SHA-256 of the verbatim files:

```
ddecd5d4db25b82bfa4a723fa51a8023f633d3eb00671c553525c5950c4b3ce3  kit.json
c9860fd8cb28160d91d4152206a8340c5312ac30e6a849d8237fa4a5712aa22f  omi.js
7492201c20d931f852319b7588096afe1319e4e77fdc638ab54c791dee1423d9  kits.js
d9bc5f19ff3b0e069e9c527177eff8579b75b10c58c236f90ee74a12341e2a2c  README.md
94a7e502b77b00b11897c5a33bad8f2c4cc3e06fc4dbb889a5e67691eff9e484  LICENSE
```
