# 07: `AnimationTree` blend and state-machine subset

**What to build:** A supported deterministic `AnimationTree` subset for blended animation and state transitions. Blend nodes, state-machine nodes, transitions, playback timing, parameters, and callbacks evaluate at fixed frames through public Godot APIs and scripts, with resource loading, scenario actions, normalized traces, diagnostics, and limits.

**Blocked by:** 06 (Animation resources and `AnimationPlayer` playback)

**Status:** resolved

- [ ] Supported `AnimationTree` blend/state-machine nodes and parameters evaluate deterministically from animation libraries and expose state, transitions, and callbacks through scripts and scenarios.
- [ ] Blending, transition timing, seek/loop behavior, and method/callback tracks integrate with `AnimationPlayer` sampling and the existing scene-tree fixed-frame clock.
- [ ] Unsupported animation-tree node types, malformed graphs/parameters, and deterministic node/depth/evaluation limits report stable diagnostics without partial tree state or traps.
- [ ] Oracle-derived scenario fixtures/goldens and focused deterministic tests cover blends, transitions, callbacks, resource loading, and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`dd0ca32`; integration `a27e9b0`). Partial: new AnimationTree goldens are Bloodot-only runtime; oracle driver executes scenario but typed-array trace normalization and simplified semantics differ. Grouped state machines, filters, advance expressions, A* travel/grouping, quaternion blending approximation, custom timeline scaling, and transition/one-shot edge semantics remain simplified/unsupported and documented in README.
