# 15: Presentation capability, docs, provenance, and tier-one gate

**What to build:** Stage 2 is releasable and auditable: the capability report and supported-surface manifest accurately describe every new presentation class/member/signal/format/flag with linked evidence, documentation covers all new behavior and diagnostics, provenance covers capture sidecars and fixtures, and tier-one macOS arm64 plus Linux x64 gates pass offline and deterministically.

**Blocked by:** 08 (SubViewport offscreen render targets), 11 (Keyboard/mouse input, InputMap, and scenario injection), 12 (Audio buses, bus layout, and live audio output), 13 (Binary resources for presentation classes), 14 (CLI `--write-movie` and capture output hardening)

**Status:** ready-for-agent

- [ ] Generated capability report and supported-surface manifest include every Stage 2 presentation class, supported member/signal/enum/format/flag, linked scenario/golden/capture evidence, and explicit unsupported members; no claimed surface lacks evidence and no unsupported call silently succeeds.
- [ ] Documentation covers supported window/display/render/audio flags, 2D rendering and composition semantics, binary resource and import formats, audio timing/mixing/buses, input and `InputMap`, scenario capture/input actions, trace events, diagnostics, exit statuses, movie workflow, and capture/golden regeneration.
- [ ] Provenance manifest records every capture sidecar and presentation fixture with oracle commit/version, generator, capture profile, license attribution, and digest; licensing stays compatible with the pinned Godot and Blood baselines.
- [ ] Tier-one macOS arm64 and Linux x64 gates pass `check`, `lint`, tests, release builds, and offline release conformance including capture cases; tests remain offline and display-free and determinism/isolation checks confirm repeated runs produce identical traces and sidecar digests with unchanged project trees.
- [ ] Headless contract tests cover host adapters for display/window, input, and audio; optional real-display smoke verification is documented without gating headless CI.
- [ ] All new stable diagnostics and exit-status mappings are documented and tested; malformed/unsupported/limit cases are covered without traps or partial cache/output/project changes.
- [ ] Final repository state has no unresolved Stage 2 out-of-scope claims, no dead Stage 1 fallback paths left by presentation work, and clean working tree after verification.
