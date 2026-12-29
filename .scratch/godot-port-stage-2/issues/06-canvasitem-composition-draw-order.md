# 06: CanvasItem composition and 2D draw order

**What to build:** Supported 2D canvas items compose like Godot: visibility, modulate/self-modulate stacking, parent-behind ordering, top-level transforms, clipping, z-ordering, y-sort, pixel snapping, and inherited texture filter/repeat modes all affect captured frames in Godot's draw order.

**Blocked by:** 05 (Sprite2D textured rendering)

**Status:** resolved

- [x] Visibility, multiplicative `modulate`/`self_modulate` inheritance, `show_behind_parent`, and `top_level` semantics affect rendering and captured frames as documented and oracle-matched.
- [x] Draw order across a canvas honors tree order together with `z_index`, `z_as_relative`, and `y_sort_enabled`, including clipping regions and `clip_contents` behavior claimed by the supported surface.
- [x] Texture filter and repeat modes inherit through item, parent, viewport, and project defaults (`nearest`/`linear` and repeat variants), and nearest/linear/repeat sampling is deterministic in the software renderer.
- [x] Pixel snapping settings claimed by the surface apply deterministic geometry rounding without changing canonical pixels between headless and windowed runs.
- [x] Multi-sprite capture scenarios exercise overlapping, clipped, top-level, z-ordered, y-sorted, modulated, and filter/repeat cases and compare PNG captures against the pinned oracle with declared policies.
- [x] Unsupported `CanvasItem` draw/material/shader/lighting members fail explicitly, and existing Stage 1 behavior remains unchanged.
- [x] Supported-surface metadata and provenance record the new composition surface and capture evidence.

## Comments

- Resolved on `integration/godot-stage-2`: visibility, modulate/self-modulate, behind-parent, top-level, z ordering, y-sort, clipping groups, pixel snapping, and inherited texture filter/repeat modes match oracle-derived multi-sprite captures; unsupported canvas members fail explicitly.
- The software renderer supports nearest/linear filtering; mipmap/anisotropic `texture_filter` values are accepted as property values but collapse to nearest/linear sampling (documented in README, not claimed as GPU mipmap parity). Existing traces/golden content is unchanged apart from oracle-provenance metadata.
