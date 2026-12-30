# 13: 3D materials, lights, shadows, and environment rendering

**What to build:** Lit 3D presentation for supported materials and environments. `StandardMaterial3D` and shared material properties, directional/omni/spot lights, the declared shadow subset, transparency/culling ordering, and `WorldEnvironment`/`Environment` background, ambient, sky, fog, and tone-mapping settings work through scripts, resources, scenarios, canonical captures, diagnostics, and limits.

**Blocked by:** 12 (3D scene core, cameras, meshes, and deterministic reference renderer)

**Status:** resolved

- [ ] Supported `StandardMaterial3D`/material properties (albedo, emission, roughness, metallic, transparency, culling, depth, textures, and declared parameters) render consistently with the reference renderer.
- [ ] `DirectionalLight3D`, `OmniLight3D`, and `SpotLight3D` color/energy/attenuation/range/angle/cull behavior and declared shadows affect 3D captures deterministically with stable light ordering.
- [ ] `WorldEnvironment`/`Environment` background, ambient, sky, fog, and tone-mapping subset works through resource loading, reflection, scripts, and scenarios with capture policies.
- [ ] Transparency ordering, culling/depth interactions, malformed material/light/environment resources, unsupported rendering features, and deterministic limits report stable diagnostics without partial state or traps.
- [ ] Scenario fixtures/goldens, declared image capture tolerances, and focused lighting/material tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`5e0b4d5`; integration `a551bd0`). Partial: runtime pixel captures are Bloodot-only with no Godot pixel-parity claim; advanced material/sky shader/environment modes remain explicit unsupported diagnostics documented in README; `emission_intensity` binding alias not in supported-surface manifest.
