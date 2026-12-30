# 09: Font resources, deterministic text layout, and glyph rasterization

**What to build:** Host-independent font resources and text layout for supported Godot font formats. Fonts load/import read-only, expose glyph metrics/kerning/fallback behavior, lay out horizontal text with alignment/wrapping/clipping/overrun behavior, and rasterize canonical glyphs into deterministic atlases for 2D/3D captures. Unsupported shaping/font features report explicit diagnostics, with resource loading, scripts, scenarios, limits, and oracle fixtures.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [ ] Supported font resources and import options load transactionally into Bloodot's isolated cache and expose metrics, glyph data, kerning, and fallback behavior through scripts and scenarios.
- [ ] Deterministic text layout covers alignment, wrapping, clipping, line spacing, overrun, and glyph metrics for supported text controls/resources.
- [ ] Canonical glyph rasterization produces repeatable atlas/text captures through the existing 2D path with declared capture policies and no host-font dependence.
- [ ] Malformed/oversized fonts, unsupported shaping/ligatures/bidirectional/emoji features, and deterministic font/text/atlas limits report stable diagnostics without partial resources or traps.
- [ ] Scenario fixtures/goldens and focused layout/metric tests cover success and failure paths; existing Stage 1/2/3 scenarios, goldens, and package boundaries remain valid.

## Comments

- 2026-12-30: Implemented and merged (`e277479`, `303a2e9`; integration `60a83c9`). Partial: `fonts-text` could be oracle-derived; text/atlas captures verified manually byte-identical but lack harness capture sidecar/policy integration; dynamic/system fonts, binary BMFont, packed/outline/OEM, and complex shaping unsupported/documented.
- 2026-12-30 (post-review update): superseded in `d7f4b03` — added registered `fonts-captures` scenario/case with text and font-atlas PNG captures plus `bloodot-runtime` sidecar policy, so capture cases now run through conformance/`--verify-release`. `fonts-text` remains Bloodot-only; unsupported dynamic/system/packed/outline/OEM/complex-shaping fonts remain documented diagnostics.
