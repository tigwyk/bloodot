# 06: Animation resources and `AnimationPlayer` playback

**What to build:** Deterministic animation authoring and playback through `Animation`, `AnimationLibrary`, and `AnimationPlayer`. Value, transform, property, method, and callback tracks play with Godot-compatible interpolation, loop/ping-pong modes, seeking, speed/pause/reverse, fixed-frame sampling, animation signals, and script callbacks, with resource loading, reflection, scenarios, diagnostics, and limits.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface)

**Status:** resolved

- [ ] `Animation`, `AnimationLibrary`, and `AnimationPlayer` resources/nodes load and expose tracks, lengths, loop modes, speeds, playback state, and signals through the shared binding layer.
- [ ] Value, transform, property, method, and callback tracks interpolate/apply in Godot order at fixed frames, including seeking, looping, ping-pong, reverse, pause, and play/stop transitions.
- [ ] Animation callbacks resolve through the shared script/binding dispatch path with freed-object safety, signals, and `await` behavior integrated with the scene tree.
- [ ] Malformed animation resources, unsupported track types/modes, and deterministic track/key/evaluation limits report stable diagnostics without partial playback state or traps.
- [ ] Scenario fixtures/goldens and focused sampling tests cover playback, tracks, signals, callbacks, resource loading, and failure paths while earlier scenarios/goldens remain valid.

## Comments

- 2026-12-30: Implemented and merged (`6bf1071`; integration `c3bb5b8`). Partial: method-track callbacks verified via native `Node2D.set_position`, no separate script-function method-track fixture; helper aliases outside manifest.
