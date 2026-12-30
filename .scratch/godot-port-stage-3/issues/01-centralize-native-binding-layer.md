# 01: Shared native binding layer

**What to build:** A single shared pure-Blood native binding layer owns supported native class member validation, Godot Variant conversion, property and method dispatch, and stable diagnostics, so existing scenario actions and the future scripting VM call the same path. Existing Stage 1/2 projects, scenarios, traces, and goldens remain unchanged; adding scripting-facing native surface requires no second dispatcher.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] Scenario-executor native property and method dispatch routes through the shared binding layer; no duplicate allow-lists or parallel dispatch remain for supported native classes and members.
- [x] The shared layer enforces supported-surface checks, argument validation, Godot value conversions, property/method dispatch, and stable diagnostics consistently for all callers.
- [x] The scripting package can depend on an injected binding interface without depending on scenario-executor or runtime internals, and without host capabilities or FFI entering the scripting package.
- [x] Existing Stage 1 and Stage 2 scenarios, tests, traces, and goldens pass unchanged, including unsupported-class and unsupported-member diagnostics.
- [x] Regression tests cover dispatch/conversion parity, shared-surface registration, and unknown class/member rejection through the centralized layer.

## Comments

- Resolved on `integration/godot-stage-3`: extracted pure `bloodot.binding` package with injected `NativeBinding` interface and shared dispatch/lifecycle/image/trace modules; runtime adapters forward through it and scenario property/method handling uses the shared facade. 249 tests pass with lint/check clean; Stage 1/2 behavior preserved.
