# 08: SubViewport offscreen render targets

**What to build:** `Viewport` and `SubViewport` provide independently rendered offscreen render targets with configurable size, transparent background, and update modes, render their child 2D content with cameras/layers, and expose viewport capture and texture access where claimed by the supported surface.

**Blocked by:** 07 (Camera2D, CanvasLayer, and root stretch framing)

**Status:** resolved

- [x] `Viewport`/`SubViewport` expose and reflect supported size, transparent-background, update-mode (always/once/disabled), and viewport-texture properties/methods, with unsupported viewport members failing explicitly.
- [x] A `SubViewport` renders its own child 2D scene tree and camera independently of the root viewport, honors update modes and transparent background, and produces deterministic canonical frames.
- [x] Scenario frame capture can target a supported viewport by name/object, and viewport resize/update transitions update capture output and rendered content consistently.
- [x] Supported cross-viewport texture display and nested viewport composition work where claimed by the supported surface manifest; unsupported combinations fail explicitly rather than drawing partial content.
- [x] Freeing owners/resources invalidates viewport targets and textures cleanly; captures after invalidation fail with stable diagnostics.
- [x] Oracle capture scenarios cover offscreen rendering, update modes, transparency, capture targets, and supported texture display; existing tests/goldens remain unchanged.
- [x] Supported-surface metadata and provenance record the new viewport surface and capture evidence.

## Comments

- Resolved on `integration/godot-stage-2`: `Viewport`/`SubViewport` offscreen rendering with size/transparency/update modes, independent camera/canvas subtrees, viewport textures and composition ordering/cycle diagnostics, targeted capture, resize/lifecycle invalidation, and oracle-derived captures.
- Existing trace content and goldens are unchanged apart from the later oracle-provenance metadata block. Known presentation notes (documented in README): nested composition captures settle after advancing frames because the oracle can show a one-frame transient, and after freeing a displayed SubViewport Bloodot clears the texture/exposes capture diagnostics rather than drawing Godot's white placeholder.
