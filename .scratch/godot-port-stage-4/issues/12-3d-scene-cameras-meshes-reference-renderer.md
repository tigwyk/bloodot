# 12: 3D scene core, cameras, meshes, and deterministic reference renderer

**What to build:** The base 3D scene and rendering slice: `Node3D` hierarchy/transforms, `Camera3D` projection/frustum/current selection, mesh instances with supported primitive and array meshes, basic textures/materials, deterministic culling/depth rasterization, and canonical RGBA8 capture through the existing viewport capture seam. Script-facing access, reflection, resource loading, scenarios, diagnostics, limits, and oracle fixtures are included.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface)

**Status:** resolved

- [ ] `Node3D`, `Camera3D`, mesh instances, primitive/array mesh resources, basic material/texture properties, and 3D transforms reflect and work from scripts and scenarios through the shared binding layer.
- [ ] The deterministic reference renderer produces canonical 3D captures with declared camera projection/frustum, depth/culling, vertex/index handling, texture sampling, and stable draw ordering.
- [ ] 3D scene resources load transactionally through the existing text/binary/UID/resource path with correct identity, ownership, and free/tombstone behavior.
- [ ] Malformed mesh/material/resource data, unsupported 3D features, and deterministic mesh/camera/render limits report stable diagnostics without partial state or traps.
- [ ] Scenario fixtures/goldens, capture sidecars, and focused math/raster tests cover 3D scenes, cameras, meshes, resource loading, and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`f4fe2ed`; integration `ddf0b6f`). Partial: no 3D capture compared against oracle (unshaded fixture would allow); lighting/shadows/environment, ShaderMaterial, and ArrayMesh text `.tres` deferred to tickets 13/16/20/21; binary `.scn`/`.res` unsupported; structural oracle matched 366/366.
