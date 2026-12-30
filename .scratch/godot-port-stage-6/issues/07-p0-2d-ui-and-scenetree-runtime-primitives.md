# 07: P0 2D/3D node, UI, and SceneTree runtime primitives

**What to build:** Implement the remaining supported node classes/methods needed by the P0 corpus: `ColorRect`, `AnimatedSprite2D`/`SpriteFrames`, node viewport/deferred/3D helpers, and the `SceneTree` group/timer/scene-transition/quit calls.

**Blocked by:** None

**Priority:** P0 — rank 7

**Status:** ready-for-agent

- [ ] `ColorRect` runtime node support (color property, CanvasItem/Control composition, draw order, visibility/modulate, headless/capture integration) with oracle-derived rendering/scene comparison where the pinned oracle supports it.
- [ ] `AnimatedSprite2D` and `SpriteFrames`: `sprite_frames` resource loading/properties, animation selection/names, `play`/`stop`/`pause`, frame progression at fixed fps, `animation_finished`/`frame_changed` signals, and deterministic headless/capture behavior; cover `dodge-the-creeps` mob/player scripts.
- [ ] P0 Node/CanvasItem/Node3D helpers: `CanvasItem.get_viewport_rect()`, `Node.set_deferred(property, value)`, `Node.reset_physics_interpolation()` (documented normalization policy from issue 01), and `Node3D.look_at_from_position()`.
- [ ] `SceneTree` P0 calls: `call_group(group, method, ...)` (deferred/group behavior), `create_timer(seconds)` returning an awaitable timer honoring fixed timestep, `reload_current_scene()`, `change_scene_to_file(path)`/`change_scene_to_packed(packed)`, and `quit(code)` with deterministic trace/exit behavior.
- [ ] Focused runtime/scenario tests cover each API, repeated-run determinism, sandbox/path errors for scene changes, signals/timers, and no project mutation; add oracle-derived conformance scenarios where feasible and honest `bloodot-runtime` labels otherwise.
- [ ] Update supported-surface class/member evidence, metadata, provenance, and README/support matrix for all additions.
- [ ] Corpus `dodge-the-creeps`, `pong`, `autoload`, `serialization`, and `kinematic-character-3d` advance past these runtime blockers.
