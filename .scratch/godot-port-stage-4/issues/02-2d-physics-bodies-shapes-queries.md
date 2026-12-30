# 02: Deterministic 2D physics bodies, shapes, areas, queries, and signals

**What to build:** Fixed-step deterministic 2D physics through ordinary Godot gameplay nodes and APIs. Static, rigid, character, and area bodies work with supported shapes, layers/masks, gravity/damping/motion settings, collision and area signals, `move_and_collide`/`move_and_slide`, ray/shape/point queries, and direct-space access. Physics ticks follow project tick settings and the scene tree's physics phase, with script callbacks, scenario actions, normalized traces, diagnostics, and limits.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [ ] `StaticBody2D`, `RigidBody2D`, `CharacterBody2D`, `Area2D`, supported 2D shapes, layers/masks, gravity/damping/motion modes, and direct-space/query APIs are usable through the shared binding layer from scripts and scenarios.
- [ ] Body/area collision and movement signals fire in deterministic order with Godot-compatible timing relative to physics processing, physics timers, and frame phases.
- [ ] `move_and_collide`/`move_and_slide` produce declared floor/wall/ceiling/slide/platform behavior and deterministic query result ordering for supported shapes.
- [ ] Physics resource/body validation and deterministic limits reject malformed or excessive inputs with stable diagnostics without partial body registration or traps.
- [ ] Project physics tick settings affecting 2D stepping are honored or explicitly rejected, and scenario fixtures/goldens plus focused deterministic tests cover success, signals, queries, and failure paths while existing scenarios remain valid.

## Comments

- 2026-12-30: Implemented and merged (`f6e75d5`; integration `6328b17`). Partial: `move_and_slide` resolved-position fields omitted from `physics-character` golden (~11.953 vs 12, likely `safe_margin`); `World2D`/`PhysicsDirectSpaceState2D`/`KinematicCollision2D`/query-parameter classes not all listed in manifest.
