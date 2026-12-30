# 11: UI focus, hover, mouse/keyboard GUI input, and control callbacks

**What to build:** Deterministic GUI interaction through the control tree. Focus traversal, hover/press/state changes, mouse and keyboard event propagation, accepted-event handling, focus signals, and widget callbacks work through the existing input injection queue and script callbacks, with normalized trace events, diagnostics, and oracle scenarios.

**Blocked by:** 10 (UI `Control` layout, themes, styleboxes, and basic widgets)

**Status:** ready-for-agent

- [ ] Control focus traversal, focus enter/exit, hover, press/release, and keyboard event propagation follow Godot's control-tree ordering and accepted-event handling.
- [ ] GUI input integrates with Stage 2/3 input injection, pointer mapping, script input callbacks, and widget state without duplicating event delivery.
- [ ] Supported buttons and basic text-input controls update state and emit signals/callbacks deterministically from injected mouse/keyboard events.
- [ ] Scenario fixtures/goldens cover focus, hover, press, keyboard, propagation, disabled/hidden controls, and failure paths; repeated runs are deterministic.
- [ ] Unsupported GUI input/widget features report stable diagnostics, and existing Stage 1/2/3 input and scenario goldens remain valid.
