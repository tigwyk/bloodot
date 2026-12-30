# 20: glTF 2.0 static scene import and cache

**What to build:** Read-only glTF 2.0 static asset import into Bloodot's isolated cache. Standard glTF scenes with node hierarchy/transforms, meshes, materials, textures, cameras, and lights load transactionally through scene/resource references and `.import` handling, with deterministic conversion, cache isolation/corruption recovery, provenance, diagnostics, and limits.

**Blocked by:** 12 (3D scene core, cameras, meshes, and deterministic reference renderer), 13 (3D materials, lights, shadows, and environment rendering)

**Status:** resolved

- [ ] Supported glTF 2.0 JSON/binary/embedded-buffer scenes convert node hierarchy, transforms, meshes, materials, textures, cameras, and lights into supported engine resources usable by scripts and scenarios.
- [ ] `.import` sidecar handling, content-addressed cache writes, corruption recovery, concurrency isolation, and project/Godot-cache immutability work through the existing import/runtime seam.
- [ ] Imported static scenes render and inspect deterministically through the 3D reference renderer with canonical traces/captures and provenance records.
- [ ] Unsupported extensions, compression (Draco/KTX2/BasisU/meshopt), sparse buffers, malformed accessors/buffers, missing dependencies, and deterministic import/asset limits report stable diagnostics without partial resources or traps.
- [ ] Scenario fixtures/goldens, malformed-asset corpora, and focused codec/cache tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`4faecf9`; integration `9c48c31`). Partial: glTF goldens/captures are explicitly Bloodot-only with no oracle parity claim; `gltf.*` diagnostics covered by scenario/golden evidence but intentionally not added to manifest diagnostics (manifest permits only `script.*`); static subset only with skins/animations/Draco/KTX2/BasisU/meshopt/sparse rejected via stable diagnostics.
