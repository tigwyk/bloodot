# 08: SubViewport offscreen render targets

**What to build:** `Viewport` and `SubViewport` provide independently rendered offscreen render targets with configurable size, transparent background, and update modes, render their child 2D content with cameras/layers, and expose viewport capture and texture access where claimed by the supported surface.

**Blocked by:** 07 (Camera2D, CanvasLayer, and root stretch framing)

**Status:** ready-for-agent

- [ ] `Viewport`/`SubViewport` expose and reflect supported size, transparent-background, update-mode (always/once/disabled), and viewport-texture properties/methods, with unsupported viewport members failing explicitly.
- [ ] A `SubViewport` renders its own child 2D scene tree and camera independently of the root viewport, honors update modes and transparent background, and produces deterministic canonical frames.
- [ ] Scenario frame capture can target a supported viewport by name/object, and viewport resize/update transitions update capture output and rendered content consistently.
- [ ] Supported cross-viewport texture display and nested viewport composition work where claimed by the supported surface manifest; unsupported combinations fail explicitly rather than drawing partial content.
- [ ] Freeing owners/resources invalidates viewport targets and textures cleanly; captures after invalidation fail with stable diagnostics.
- [ ] Oracle capture scenarios cover offscreen rendering, update modes, transparency, capture targets, and supported texture display; existing tests/goldens remain unchanged.
- [ ] Supported-surface metadata and provenance record the new viewport surface and capture evidence.
