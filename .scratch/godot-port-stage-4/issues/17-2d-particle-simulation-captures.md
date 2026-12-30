# 17: Deterministic 2D particle simulation and captures

**What to build:** Seeded fixed-step 2D particle effects through supported `CPUParticles2D`/`GPUParticles2D` nodes and process materials. Emission shapes, amount, lifetime, explosiveness, one-shot, preprocess, randomness, gravity, velocity, color/scale curves, and declared particle properties simulate deterministically and render into canonical captures through the existing 2D path.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface)

**Status:** resolved

- [ ] Supported `CPUParticles2D`/`GPUParticles2D` nodes and process materials/resources expose declared properties and state through scripts, reflection, and scenarios.
- [ ] Particle emission and evolution are seeded and fixed-frame deterministic for supported shapes, curves, ramps, lifetimes, explosiveness, one-shot, preprocess, and gravity/velocity settings.
- [ ] 2D particle rendering and canonical captures compose with existing `Node2D` transforms/visibility/draw order and capture policies.
- [ ] Malformed particle resources/curves, unsupported particle shaders/features, and deterministic particle/emission/evaluation limits report stable diagnostics without partial simulation state or traps.
- [ ] Scenario fixtures/goldens, repeat-run determinism checks, and focused simulation tests cover success and failure paths while preserving earlier scenarios/goldens.

## Comments

- 2026-12-30: Implemented and merged (`dd934da`; integration `c3d6d3f`). Partial: `stage4-particles-surface` and `stage4-particles-render` oracle-verified; sim/diagnostics/capture cases Bloodot-only (fixed-seed sim could be oracle-derived); particle shader material wired.
