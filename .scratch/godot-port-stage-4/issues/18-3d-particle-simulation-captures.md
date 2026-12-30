# 18: Deterministic 3D particle simulation and captures

**What to build:** Seeded fixed-step 3D particle effects through supported `CPUParticles3D`/`GPUParticles3D` nodes and process materials. Supported 3D emission shapes, particle properties/curves, deterministic simulation, and canonical 3D captures integrate with the Stage 4 3D reference renderer and capture policies.

**Blocked by:** 13 (3D materials, lights, shadows, and environment rendering), 17 (Deterministic 2D particle simulation and captures)

**Status:** resolved

- [ ] Supported `CPUParticles3D`/`GPUParticles3D` nodes, emission shapes, process materials/resources, and particle properties expose declared state through scripts, reflection, and scenarios.
- [ ] 3D particles simulate deterministically on the fixed-frame clock with seeded randomness and render through the 3D reference renderer with canonical capture/tolerance policies.
- [ ] Particle transforms, visibility, camera projection, and scene-tree lifecycle/free behavior stay consistent with 3D rendering and simulation state.
- [ ] Malformed 3D particle resources, unsupported features, and deterministic particle/emission/evaluation limits report stable diagnostics without partial simulation state or traps.
- [ ] Scenario fixtures/goldens, repeat-run determinism checks, and focused simulation/render tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`ee659f8`; integration `7c0c91d`). Partial: all five new 3D particle cases are explicitly Bloodot-only runtime goldens/captures with no Godot pixel-parity claim; oracle driver not extended for 3D particle surface derivation; GPU point emission shapes, trails, sub-emitters, draw passes >1, rotation-3D/scale-3D process modes, and advanced process material features remain unsupported diagnostics.
