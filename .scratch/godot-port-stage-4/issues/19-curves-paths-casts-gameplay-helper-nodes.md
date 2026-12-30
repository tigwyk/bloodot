# 19: Curves, paths, casts, and gameplay helper nodes

**What to build:** Supported gameplay helper nodes and resources that ordinary scenes use alongside physics, navigation, and rendering: `Path2D`/`Path3D` and followers, `RayCast2D`/`RayCast3D`, `ShapeCast2D`/`ShapeCast3D`, `SpringArm3D`, `RemoteTransform2D`/`RemoteTransform3D`, supported 2D lights/occluders/`CanvasModulate`, and declared curve/grid helper behavior. They expose public APIs, scripts, scenarios, normalized traces, diagnostics, and limits.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface), 02 (Deterministic 2D physics bodies, shapes, areas, queries, and signals), 03 (Deterministic 3D physics bodies, shapes, areas, joints, and character movement), 12 (3D scene core, cameras, meshes, and deterministic reference renderer)

**Status:** resolved

- [ ] Supported path/follower, ray/shape cast, spring-arm, and remote-transform nodes/resources load, reflect, and update through the shared binding layer at Godot-aligned frame/physics phases.
- [ ] 2D light/occluder/`CanvasModulate` behavior integrates deterministically with the existing 2D renderer and canonical captures.
- [ ] Cast queries, path progression, spring-arm collision, and remote transform propagation integrate with Stage 4 physics and 3D/2D transforms without duplicating dispatch.
- [ ] Malformed curves/paths/resources, unsupported helper features, and deterministic node/query/render limits report stable diagnostics without partial state or traps.
- [ ] Scenario fixtures/goldens and focused transform/query tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`f72695b`; integration `ae59ea7`). Partial: `stage4-helpers` oracle-derived; `stage4-helpers-runtime` Bloodot-only for ShapeCast sampling/SpringArm3D approximations; 2D lighting/occluder shadows are Bloodot-defined approximations (no separate rendered capture sidecar case); PathFollow3D tilt/rotation-mode edge cases not oracle-verified beyond defaults/properties.
