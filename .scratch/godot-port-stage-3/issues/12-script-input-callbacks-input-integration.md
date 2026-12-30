# 12: Script input callbacks and input integration

**What to build:** Scripted nodes receive supported keyboard, mouse, and focus input through `_input`, `_unhandled_input`, input callbacks, and shortcuts in Godot order after input-map processing and before process callbacks. Host-window input and deterministic scenario injection share the same path, action matching and pointer coordinate mapping follow Stage 2 rules, and callback invocation respects handled events, propagation, node pause/process behavior, and freed/disabled nodes. Scenario fixtures and oracle-derived goldens cover the input callback surface without requiring a display server.

**Blocked by:** 11 (Script node lifecycle, processing, and `@onready`/`%UniqueName`)

**Status:** resolved

- [x] Script input callbacks receive supported `InputEventKey`, `InputEventMouseButton`, `InputEventMouseMotion`, focus, and shortcut-compatible events with correct modifiers, pressed/echo state, keycodes, and action matching in Godot order relative to input-map updates, `_input`, `_unhandled_input`, and process callbacks.
- [x] Host-window input and scenario injected input share the same event queue and deterministic frame timing; `set_input_as_handled`/handled propagation, event swallowing, and pointer coordinate mapping through window/viewport/stretch transforms match Stage 2 and Godot.
- [x] Input callback dispatch follows node process-mode/pause rules and safely skips freed, disabled, or disconnected script targets without stale invocation; invalid input events or unsupported event types produce the documented diagnostics.
- [x] Scenario fixtures and oracle-derived goldens cover keyboard/mouse injection, action/shortcut dispatch, handled/unhandled ordering, coordinate mapping, pause/process modes, and freed targets; normal tests remain offline/display-free and deterministic.
- [x] Earlier Stage 1/2/3 scenarios and goldens remain valid, and the project tree remains byte-for-byte unchanged.

## Comments

- Resolved on `integration/godot-stage-3`: added script-visible InputEvent/Input/InputMap globals, `_input`/`_shortcut_input`/`_unhandled_key_input`/`_unhandled_input` dispatch in Godot order, handled propagation, process-mode/pause/freed-script handling, process-input flags, pointer/stretch mapping, and `script-input-*` oracle fixtures/goldens. 310 tests pass; oracle cases verified. Known limits: `InputEvent*.new()`, `Input.parse_input_event`, `Shortcut` resources, and native `Node.NOTIFICATION_*` constants remain explicit unsupported/future surface; host-window and scenario input share the same pending queue.
