# 01: Centralize supported scene/resource validation

**What to build:** A single shared registry decides which scene node classes, resource classes, and properties Bloodot supports, so startup parsing, scene loading, scenario reflection/dispatch, and future presentation/binary loaders agree. Existing Stage 1 behavior, diagnostics, traces, and goldens remain unchanged; adding a Stage 2 class or property becomes one registration instead of scattered allow-lists.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] All Stage 1 node/resource class and property validation paths consult the shared registry instead of maintaining separate allow-lists.
- [x] Existing Stage 1 scenarios, tests, traces, and goldens pass unchanged, including current unsupported-class and unsupported-property diagnostics.
- [x] Registry regression tests prove node loading, resource loading, and scenario reflection/dispatch agree for the supported Stage 1 classes and reject unknown classes/properties consistently.
- [x] The registry exposes enough class/property metadata for presentation classes and binary resource loading to register their surface without duplicating validation rules.

## Comments

- Resolved on `integration/godot-stage-2`: shared `bloodot.core.surface_registry` now drives startup parsing, node/resource loading, reflection/dispatch, and presentation/binary registration; regression tests cover consistency and unknown rejection without changing Stage 1 behavior.
