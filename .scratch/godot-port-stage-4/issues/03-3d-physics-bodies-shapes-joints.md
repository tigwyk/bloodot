# 03: Deterministic 3D physics bodies, shapes, areas, joints, and character movement

**What to build:** Fixed-step deterministic 3D physics through standard Godot gameplay nodes. Static, rigid, character, and area bodies work with supported 3D shapes, layers/masks, gravity/damping/motion settings, collision and area signals, `move_and_collide`/`move_and_slide`, ray/shape/point queries, direct-space access, and supported joints. Physics timing aligns with the scene-tree physics phase, scripts, scenarios, traces, diagnostics, and limits.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface), 02 (Deterministic 2D physics bodies, shapes, areas, queries, and signals)

**Status:** resolved

- [ ] `StaticBody3D`, `RigidBody3D`, `CharacterBody3D`, `Area3D`, supported 3D shapes, layers/masks, gravity/damping/motion settings, and direct-space/query APIs work from scripts and scenarios through the shared binding layer.
- [ ] Collision/area signals, `move_and_collide`/`move_and_slide` floor/wall/ceiling behavior, query ordering, and supported joints match Godot's declared 3D physics behavior and deterministic step ordering.
- [ ] 3D physics integrates with existing fixed-step physics scheduling, script lifecycle/callbacks, physics timers, frame phases, and object free/tombstone behavior without a duplicate simulation path.
- [ ] Malformed shapes/resources, unsupported joints/solver modes, and deterministic physics limits report stable diagnostics with no partial registration or traps; project settings affecting stepping are honored or explicitly rejected.
- [ ] Oracle-derived scenario fixtures/goldens and focused deterministic tests cover 3D bodies, signals, character movement, queries, joints, and failure paths, preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented with canonical Node3D and merged (`45975bc`; integration `3769290`). Partial: box-cylinder contacts use capsule-proxy approximation; hinge/cone limits and motors accepted but not physically solved; no separate 3D settings/diagnostics conformance fixture; joint manifest evidence minimal.
- 2026-12-30 (post-review update): superseded in `d7f4b03` — `Joint3D.set_param`/`set_flag` now fail explicitly with `physics.joint_param_unsupported` rather than silently ignoring limits/motors; overlapping unsupported 3D shape pairs (including cylinder with box/capsule/cylinder) fail explicitly with `physics.unsupported_shape_pair`, and `physics3d-diagnostics` covers both. Remaining limitations: point-anchor joint solving only (no limits/motors/softness) and analytic contacts only for supported shape pairs.
