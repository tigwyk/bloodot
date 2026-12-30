# 10: UI `Control` layout, themes, styleboxes, and basic widgets

**What to build:** Godot-style 2D UI through `Control` nodes and supported widgets. Anchors, offsets, margins, minimum sizes, grow directions, containers, viewport resize reflow, themes, theme type variations, styleboxes, and basic panels/boxes/labels/buttons/text-input controls render and behave through public APIs, resources, scripts, scenarios, diagnostics, and limits.

**Blocked by:** 09 (Font resources, deterministic text layout, and glyph rasterization)

**Status:** resolved

- [ ] `Control` layout properties, containers, anchors/offsets, reflow on viewport resize, and supported widget nodes/resources load, reflect, and render through the 2D presentation path.
- [ ] `Theme`, styleboxes, font/color overrides, and theme type variations resolve in Godot fallback order and update deterministically when changed.
- [ ] Supported widgets including panels, boxes, margins, labels, buttons, and basic text input expose state, text/font integration, and script/scenario access through the shared binding layer.
- [ ] Layout invalidation, resize, visibility, and scene-tree lifecycle/free behavior are deterministic and integrated with existing input and capture systems.
- [ ] Malformed themes/styles/resources, unsupported widgets/properties, and deterministic layout/widget/theme limits report stable diagnostics; scenario fixtures/goldens and focused layout tests pass without regressing earlier goldens.

## Comments

- 2026-12-30: Implemented and merged (`d1b69a6`; integration `a462131`). Depth regression fixed with deterministic 64-level scene limit (`scene.depth_limit_exceeded`), per-case `normalize_events` only (no global `font_imported` stripping); UI/global oracle checked. No known gaps.
