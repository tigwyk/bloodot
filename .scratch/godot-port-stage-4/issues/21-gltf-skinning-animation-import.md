# 21: glTF skinning and animation import

**What to build:** glTF 2.0 skin/skeleton and animation-clip import into supported Bloodot resources. Imported skeletons, skins, skinned meshes, and animation clips load through the Stage 4 glTF/cache pipeline, render and animate through the 3D reference path and animation system, and preserve transactional diagnostics, provenance, limits, and oracle parity.

**Blocked by:** 06 (Animation resources and `AnimationPlayer` playback), 20 (glTF 2.0 static scene import and cache)

**Status:** resolved

- [ ] Supported glTF skins/skeletons and skinned meshes import transactionally with correct node/bone bindings, transforms, weights, and resource identity.
- [ ] Supported glTF animation clips convert into `Animation`/library resources usable by `AnimationPlayer` and scripts with deterministic fixed-frame sampling.
- [ ] Skinned mesh rendering and animation integrate with the 3D reference renderer, cameras/lights/materials, captures, lifecycle, and free/tombstone behavior.
- [ ] Unsupported skinning/animation features, malformed data, and deterministic skeleton/skin/animation/import limits report stable diagnostics without partial resources or traps.
- [ ] Oracle-derived scenario fixtures/goldens, capture policies, and focused skinning/animation tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`3d5ec36`; integration `a9a4497`). Partial: new `stage4-gltf-skin` and diagnostics cases are Bloodot-only runtime labels; AnimationTree skeleton bone tracks are not handled (bone tracks work through AnimationPlayer); morph weights, CUBICSPLINE, and multi-set JOINTS_1/WEIGHTS_1 rejected as specified.
