# 04: Navigation 2D regions, agents, obstacles, and deterministic pathfinding

**What to build:** Deterministic 2D navigation through ordinary Godot nodes and APIs. Navigation maps, regions, agents, and obstacles load supported navigation data, expose target/path/arrival signals and path queries, and run bounded deterministic pathfinding and avoidance with synchronous map updates. Behavior is available to scripts and scenarios with normalized traces, diagnostics, limits, and oracle fixtures.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [ ] `NavigationRegion2D`, `NavigationAgent2D`, navigation obstacles, navigation maps/queries, path/target/arrival signals, and layer/link behavior are accessible through the shared binding layer from scripts and scenarios.
- [ ] Supported navigation polygon/grid data loads transactionally and produces deterministic, bounded paths and obstacle avoidance results with stable tie-breaking.
- [ ] Synchronous navigation map updates and scene-tree lifecycle/free behavior keep agents and regions consistent without timing or thread dependence.
- [ ] Invalid navigation resources, unsupported data/modes, and deterministic navigation limits report stable diagnostics without partial map registration or traps.
- [ ] Scenario fixtures/goldens and focused deterministic path tests cover regions, agents, obstacles, paths, signals, and failure paths while earlier scenarios remain valid.

## Comments

- 2026-12-30: Implemented with real RID Variant support and merged (`71f3d19`; integration `96da372`). Partial: `path_rids` empty under default metadata flags; `navigation-2d` oracle-derived while details/diagnostics Bloodot-only; NavigationPolygon outlines/baking and async/RID-server extras unsupported.
- 2026-12-30 (post-review update): superseded in `d7f4b03` — navigation query result `path_rids`/owner arrays are now populated with deterministic map/region/link RIDs when requested by metadata flags, and `navigation-2d-details` golden was updated. Details/diagnostics remain Bloodot-only; navigation extras listed above remain unsupported.
