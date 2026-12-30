# 06: InputMap and InputEvent runtime script APIs

**What to build:** Add the runtime `InputMap` action/event APIs and `InputEvent` helpers used by real input-remapping projects, backed by the same parsed project InputMap state.

**Blocked by:** None

**Priority:** P0 — rank 6

**Status:** ready-for-agent

- [ ] Support `InputMap.get_actions()`, `has_action(action)`, `action_get_events(action)`, `action_erase_events(action)`, and `action_add_event(action, event)` over parsed project InputMap definitions, with Godot-compatible return arrays, missing-action behavior, and deterministic ordering.
- [ ] Support `InputEvent` script surface needed by the corpus: `as_text()`, event object identity/fields for `InputEventKey`, `InputEventMouse*`, `InputEventJoypadButton`, and `InputEventJoypadMotion`; ensure `InputEvent`/`InputEventKey`/joypad event objects returned by `InputMap.action_get_events` can be inspected/stored in dictionaries and passed to `InputMap.action_add_event`.
- [ ] `input-mapping` runtime path (`KeyPersistence.gd` startup, `ActionRemapButton.gd` remapping) compiles and executes through `project validate`/`run` once issues 01–04 land; `user://keymaps.dat` persistence uses the bounded object-bearing Variant path from issue 04.
- [ ] Add scenario/runtime/pure tests for action lookup/iteration, event add/erase/read, event `as_text` formatting, missing actions, and deterministic repeated runs; add oracle-derived comparisons for InputMap/InputEvent public behavior where the pinned oracle supports it.
- [ ] Update supported-surface/class/format metadata and evidence/provenance/docs for InputMap, InputEvent, and joypad event classes.
- [ ] Corpus `input-mapping` no longer fails on InputMap/InputEvent member gaps; `pong` and `serialization` advance past input event APIs where exercised.
