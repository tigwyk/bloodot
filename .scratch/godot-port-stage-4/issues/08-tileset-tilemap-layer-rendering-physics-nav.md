# 08: `TileSet` and `TileMapLayer` rendering, cells, physics, and navigation data

**What to build:** Ordinary 2D tile-based levels using `TileSet`, atlas sources, and `TileMapLayer`. Tiles and layers load as resources, render through the existing 2D presentation path with transforms/visibility/modulation, and carry supported physics and navigation data into Stage 4 physics/navigation. Scripts and scenarios can inspect/mutate cells with stable diagnostics, limits, and oracle fixtures.

**Blocked by:** 02 (Deterministic 2D physics bodies, shapes, areas, queries, and signals), 04 (Navigation 2D regions, agents, obstacles, and deterministic pathfinding)

**Status:** ready-for-agent

- [ ] `TileSet`, atlas/tile sources, `TileMapLayer` layers, cells, transforms, visibility, modulation, and tile data load and reflect through the shared binding layer.
- [ ] Tile rendering composes deterministically with existing `Node2D` draw order, cameras, viewports, and captures; tile cell updates are observable through scripts/scenarios.
- [ ] Supported tile physics and navigation layers feed deterministic 2D physics/navigation state and signals with no editor-only baking requirement.
- [ ] Malformed tilesets/layers, unsupported tile data/modes, and deterministic tile/layer/render limits report stable diagnostics without partial registration or traps.
- [ ] Scenario fixtures/goldens and focused tests cover rendering, cells, physics/navigation data, resource loading, and failure paths while preserving earlier scenarios/goldens.
