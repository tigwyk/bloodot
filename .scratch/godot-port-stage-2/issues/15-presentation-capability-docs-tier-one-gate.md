# 15: Presentation capability, docs, provenance, and tier-one gate

**What to build:** Stage 2 is releasable and auditable: the capability report and supported-surface manifest accurately describe every new presentation class/member/signal/format/flag with linked evidence, documentation covers all new behavior and diagnostics, provenance covers capture sidecars and fixtures, and tier-one macOS arm64 plus Linux x64 gates pass offline and deterministically.

**Blocked by:** 08 (SubViewport offscreen render targets), 11 (Keyboard/mouse input, InputMap, and scenario injection), 12 (Audio buses, bus layout, and live audio output), 13 (Binary resources for presentation classes), 14 (CLI `--write-movie` and capture output hardening)

**Status:** resolved

- [x] Generated capability report and supported-surface manifest include every Stage 2 presentation class, supported member/signal/enum/format/flag, linked scenario/golden/capture evidence, and explicit unsupported members; no claimed surface lacks evidence and no unsupported call silently succeeds.
- [x] Documentation covers supported window/display/render/audio flags, 2D rendering and composition semantics, binary resource and import formats, audio timing/mixing/buses, input and `InputMap`, scenario capture/input actions, trace events, diagnostics, exit statuses, movie workflow, and capture/golden regeneration.
- [x] Provenance manifest records every capture sidecar and presentation fixture with oracle commit/version, generator, capture profile, license attribution, and digest; licensing stays compatible with the pinned Godot and Blood baselines.
- [x] Tier-one macOS arm64 and Linux x64 gates pass `check`, `lint`, tests, release builds, and offline release conformance including capture cases; tests remain offline and display-free and determinism/isolation checks confirm repeated runs produce identical traces and sidecar digests with unchanged project trees.
- [x] Headless contract tests cover host adapters for display/window, input, and audio; optional real-display smoke verification is documented without gating headless CI.
- [x] All new stable diagnostics and exit-status mappings are documented and tested; malformed/unsupported/limit cases are covered without traps or partial cache/output/project changes.
- [x] Final repository state has no unresolved Stage 2 out-of-scope claims, no dead Stage 1 fallback paths left by presentation work, and clean working tree after verification.

## Comments

- Resolved on `integration/godot-stage-2`: capability report/supported-surface evidence, provenance and licensing docs, README coverage, determinism/isolation checks, reproducible render-capable oracle build script and recorded oracle provenance, and macOS arm64 + Linux x64 tier-one gates all pass. Code review remediation covered visibility/docs, shared sidecar/import-cache helpers, accurate oracle/headless/Bloodot-only reporting, capture profile resolution, audio profile fixes, CLI scope cleanup, and remaining documented pinned-UI limitations. Final gates: 245 tests, 82 offline conformance cases, 72 oracle + 10 Bloodot-only cases, and Linux x64 Docker check/lint/test/release/verify-release.
