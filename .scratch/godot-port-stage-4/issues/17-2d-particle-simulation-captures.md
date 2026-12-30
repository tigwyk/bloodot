# 17: Deterministic 2D particle simulation and captures

**What to build:** Seeded fixed-step 2D particle effects through supported `CPUParticles2D`/`GPUParticles2D` nodes and process materials. Emission shapes, amount, lifetime, explosiveness, one-shot, preprocess, randomness, gravity, velocity, color/scale curves, and declared particle properties simulate deterministically and render into canonical captures through the existing 2D path.

**Blocked by:** 01 (3D math, curves, and shared gameplay value surface)

**Status:** ready-for-agent

- [ ] Supported `CPUParticles2D`/`GPUParticles2D` nodes and process materials/resources expose declared properties and state through scripts, reflection, and scenarios.
- [ ] Particle emission and evolution are seeded and fixed-frame deterministic for supported shapes, curves, ramps, lifetimes, explosiveness, one-shot, preprocess, and gravity/velocity settings.
- [ ] 2D particle rendering and canonical captures compose with existing `Node2D` transforms/visibility/draw order and capture policies.
- [ ] Malformed particle resources/curves, unsupported particle shaders/features, and deterministic particle/emission/evaluation limits report stable diagnostics without partial simulation state or traps.
- [ ] Scenario fixtures/goldens, repeat-run determinism checks, and focused simulation tests cover success and failure paths while preserving earlier scenarios/goldens.
