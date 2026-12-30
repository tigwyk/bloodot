# 14: 3D render targets and windowed 3D presentation

**What to build:** 3D content rendered into `Viewport`/`SubViewport` render targets and presented in the existing windowed runtime path. `ViewportTexture` composition, root 3D capture/presentation, camera/viewport sizing, and live window presentation use the same deterministic reference output without letting the display/GPU path affect simulation or goldens.

**Blocked by:** 12 (3D scene core, cameras, meshes, and deterministic reference renderer), 13 (3D materials, lights, shadows, and environment rendering)

**Status:** resolved

- [ ] `Viewport`/`SubViewport` 3D rendering, independent camera/size/update modes, and `ViewportTexture` display compose with existing 2D/UI viewport behavior through scripts, resources, and scenarios.
- [ ] Root 3D scenes render into canonical PNG captures and windowed presentation through the existing host presentation seam while preserving deterministic fixed-frame output.
- [ ] Window resize/stretch, viewport sizing, camera changes, and freeing render targets keep capture dimensions and resource lifetimes coherent.
- [ ] Unsupported 3D viewport/display features, malformed render-target resources, and deterministic viewport/render limits report stable diagnostics without partial state or traps.
- [ ] Scenario fixtures/goldens and capture sidecars plus focused viewport/window tests cover 3D render targets, composition, presentation, and failure paths without regressing earlier goldens.

## Comments

- 2026-12-30: Implemented and merged (`e7e013b`; integration `08a11ea`). Partial: `stage4-viewport3d` structural oracle verified; runtime composition/capture and diagnostics cases are Bloodot-only; live display/GPU smoke documentation covers optional manual checks.
