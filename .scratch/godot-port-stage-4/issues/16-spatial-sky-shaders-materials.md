# 16: `spatial` and `sky` shader evaluation with 3D material integration

**What to build:** Supported Godot Shading Language shaders for 3D materials and sky/environment rendering. Spatial and sky shaders compile/evaluate through the deterministic reference renderer with supported uniforms, textures, built-ins, lighting/environment outputs, `ShaderMaterial` parameters, and capture policies, sharing the Stage 4 shader front end.

**Blocked by:** 13 (3D materials, lights, shadows, and environment rendering), 15 (Godot Shading Language front end and `canvas_item` shader evaluation)

**Status:** resolved

- [ ] Supported `spatial` shaders integrate with `ShaderMaterial`, mesh rendering, lighting, lighting outputs, textures, and uniforms in deterministic 3D captures.
- [ ] Supported `sky` shaders integrate with `WorldEnvironment`/sky rendering and deterministic environment captures.
- [ ] Shader parameter changes, uniform/texture binding, and material inheritance update rendered output deterministically through scripts and scenarios.
- [ ] Unsupported spatial/sky shader constructs, built-ins, includes, GPU-only features, and deterministic shader/lighting/evaluation limits report stable diagnostics without partial material/environment state or traps.
- [ ] Oracle-derived scenario fixtures/goldens, capture policies, and focused shader/render tests cover spatial/sky success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`6d6e1f7`; integration `a101197`). Partial: spatial/sky runtime and diagnostics captures are Bloodot-only with no pixel-parity claim; documented reference semantics (model-space vertex vs world-space fragment VERTEX/NORMAL, +Y/+X sky ambient sampling, zero/white default UV2/vertex color); unsupported matrices/arrays/indexing, `light()`, `sky_cover`, includes/preprocessor, GPU-only texture functions, particles/fog/texture_blit modes, and unsupported render modes/built-ins.
