# 07: Camera2D, CanvasLayer, and root stretch framing

**What to build:** `Camera2D` controls the visible 2D region, `CanvasLayer` separates HUD/foreground layers with their own ordering and transforms, and project root stretch settings scale/letterbox the viewport, so captured frames and resized presentation frame content like Godot.

**Blocked by:** 06 (CanvasItem composition and 2D draw order)

**Status:** ready-for-agent

- [ ] `Camera2D` exposes/reflects supported enabled, current selection, zoom, offset, anchor mode, and ignore-rotation behavior; camera selection follows Godot's tree/current rules and non-enabled cameras do not affect framing.
- [ ] `CanvasLayer` exposes/reflects supported layer ordering, visibility, transform/offset, and viewport-following behavior; layers draw above/below the root canvas in Godot layer order.
- [ ] Project stretch mode, aspect, and scale settings produce the root viewport's stretch transform, including aspect handling and transparent background, consistently for rendering and capture dimensions.
- [ ] Window/viewport resize and root size changes update framing and capture dimensions coherently under stretch settings; captures and traces remain deterministic across repeated runs.
- [ ] Oracle capture scenarios cover camera framing, layer ordering/hiding, stretch modes/aspects, and resize behavior; unsupported camera/layer/stretch settings fail explicitly.
- [ ] Existing Stage 1 tests/goldens remain unchanged, and supported-surface metadata/provenance record the new camera, layer, and stretch evidence.
