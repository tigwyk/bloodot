# 05: Sprite2D textured rendering

**What to build:** `Sprite2D` renders its selected texture in the canonical 2D renderer, honoring centered/offset placement, flip flags, frame grids, region rectangles, and the existing `Node2D`/`CanvasItem` transform state, so ordinary sprite scenes appear and capture like the pinned Godot oracle.

**Blocked by:** 02 (Capture seam and deterministic root viewport rendering), 04 (Image resources, source image import, and cache)

**Status:** resolved

- [x] `Sprite2D` exposes and reflects its supported texture, centering/offset, flip, frame, frame-coords, region, and region-enabled properties and supported methods, with unsupported members failing explicitly.
- [x] The canonical renderer draws the selected texture frame/region as a textured quad using Godot's centered/offset/flip/frame-grid/region rules and transforms it through the node's local/global `Node2D` transform.
- [x] Missing, invalid, freed, or unsupported texture references and invalid frame/region combinations produce stable diagnostics or documented degenerate behavior without partial draws or crashes.
- [x] Capture scenarios render single and transformed sprites against the root viewport and compare PNG frames with the pinned Godot oracle using declared exact/tolerance policy; mismatch reports identify pixel differences.
- [x] Repeated fixed-fps runs produce byte-identical trace and PNG output, and existing Stage 1 scenarios/goldens remain unchanged.
- [x] Supported-surface metadata and provenance record the new `Sprite2D` surface and capture evidence.

## Comments

- Resolved on `integration/godot-stage-2`: `Sprite2D` reflection/geometry/frame/region/flip/offset rules and canonical textured-quad software rendering match oracle-derived captures, with safe invalid/missing texture handling and provenance/surface metadata.
- Existing Stage 1 traces/goldens are unchanged apart from the later oracle-provenance metadata block and the former Sprite2D-unsupported test/scenario moving to `Sprite3D` because `Sprite2D` is now supported; trace content did not change.
