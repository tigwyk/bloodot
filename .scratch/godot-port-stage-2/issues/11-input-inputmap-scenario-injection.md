# 11: Keyboard/mouse input, InputMap, and scenario injection

**What to build:** Windowed runs receive keyboard and mouse input through the host window, update `Input` state and project-defined `InputMap` actions in Godot order, map pointer coordinates through window/viewport/stretch transforms, and expose the same path to deterministic scenario input injection for oracle parity.

**Blocked by:** 03 (Windowed run, display settings, and window host), 07 (Camera2D, CanvasLayer, and root stretch framing)

**Status:** resolved

- [x] The window host queues key press/release (keycode, physical keycode, modifiers), mouse button press/release, mouse motion, and focus/close events; unsupported input devices/events fail or are ignored explicitly per documented contract.
- [x] Input events are processed at the deterministic input point before process callbacks, `Input` exposes pressed/just-pressed/just-released key/button/action/mouse-position/velocity queries, just states clear at frame boundaries, and `InputMap` loads project-defined action names/bindings with documented deadzone handling.
- [x] Pointer coordinates are normalized through the active window/viewport/stretch transform so reported positions match visible 2D content; resize/focus transitions keep mapping coherent.
- [x] Trace events normalize input into stable JSON fields with no host scan codes or addresses; deterministic `inject_input` scenario actions use the same queue/path as real host events and match the pinned Godot oracle.
- [x] Unsupported input event types in project `InputMap` fail explicitly at load; invalid scenario input payloads produce stable `scenario.malformed`/`scenario.argument_invalid` diagnostics.
- [x] Scenario tests/goldens cover key/mouse transitions, just-state timing, action strength/pressed state, coordinate mapping, event ordering relative to process callbacks, and injection; headless contract tests require no real input device.
- [x] Supported-surface metadata and provenance record the input/InputMap surface and evidence.

## Comments

- Resolved on `integration/godot-stage-2`: keyboard/mouse host queueing and deterministic `inject_input`, normalized input trace events, `Input`/`InputMap` state/actions/deadzones/just-state timing, stretch-aware pointer coordinate mapping, `Input.mouse_mode` state/reflection, and oracle-compared transition/pointer scenarios. Host cursor hide/confine is documented as limited by the pinned UI package. Only project-defined InputMap actions are loaded; built-in `ui_*` actions and `InputEvent` resources are explicitly not synthesized and are documented in README.
