# 05: Navigation 3D regions, navmesh data, agents, obstacles, and pathfinding

**What to build:** Deterministic 3D navigation through ordinary Godot nodes and APIs. `NavigationRegion3D`, `NavigationAgent3D`, navigation obstacles, supported navmesh/grid data loading and bounded baking, path queries, target/arrival signals, and deterministic avoidance work through scripts, scenarios, normalized traces, diagnostics, and limits.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface), 04 (Navigation 2D regions, agents, obstacles, and deterministic pathfinding)

**Status:** ready-for-agent

- [ ] `NavigationRegion3D`, `NavigationAgent3D`, 3D obstacles/maps, supported navmesh/grid data, path queries, and navigation signals work through the shared binding layer from scripts and scenarios.
- [ ] Supported 3D navmesh data loads and bounded baking/update semantics produce deterministic paths and avoidance with stable tie-breaking and fixed-frame behavior.
- [ ] 3D navigation integrates with existing scene-tree lifecycle, free/tombstone rules, and navigation map update ordering without wall-clock or background-thread dependence.
- [ ] Malformed navmesh/navigation resources, unsupported modes, and deterministic limits produce stable diagnostics with no partial map state or traps.
- [ ] Oracle-derived scenario fixtures/goldens and focused deterministic path/baking tests cover 3D navigation success and failure paths while preserving earlier scenarios/goldens.
