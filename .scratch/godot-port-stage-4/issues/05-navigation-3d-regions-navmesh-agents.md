# 05: Navigation 3D regions, navmesh data, agents, obstacles, and pathfinding

**What to build:** Deterministic 3D navigation through ordinary Godot nodes and APIs. `NavigationRegion3D`, `NavigationAgent3D`, navigation obstacles, supported navmesh/grid data loading and bounded baking, path queries, target/arrival signals, and deterministic avoidance work through scripts, scenarios, normalized traces, diagnostics, and limits.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface), 04 (Navigation 2D regions, agents, obstacles, and deterministic pathfinding)

**Status:** resolved

- [ ] `NavigationRegion3D`, `NavigationAgent3D`, 3D obstacles/maps, supported navmesh/grid data, path queries, and navigation signals work through the shared binding layer from scripts and scenarios.
- [ ] Supported 3D navmesh data loads and bounded baking/update semantics produce deterministic paths and avoidance with stable tie-breaking and fixed-frame behavior.
- [ ] 3D navigation integrates with existing scene-tree lifecycle, free/tombstone rules, and navigation map update ordering without wall-clock or background-thread dependence.
- [ ] Malformed navmesh/navigation resources, unsupported modes, and deterministic limits produce stable diagnostics with no partial map state or traps.
- [ ] Oracle-derived scenario fixtures/goldens and focused deterministic path/baking tests cover 3D navigation success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented on ticket 12 canonical Node3D and merged (`2c709c4`; integration `a3b9dab`). Partial: `navigation-3d` oracle-verified; details/diagnostics Bloodot-only; NavigationPolygon baking/async extras unsupported/limited.
- 2026-12-30 (post-review update): superseded in `d7f4b03` — navigation 3D query result `path_rids`/owner arrays are now populated (with deterministic map/region/link RIDs when requested), and `navigation-3d-details` golden was updated. Details/diagnostics remain Bloodot-only; baking/async extras remain limited/unsupported.
