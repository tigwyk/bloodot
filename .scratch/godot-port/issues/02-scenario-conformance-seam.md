# 02: Scenario conformance seam and oracle goldens

**What to build:** The single primary test seam: a real Godot fixture project plus a declarative scenario executed by both Bloodot's built-in runner and a GDScript oracle driver using only public Godot APIs, with both sides producing the same normalized JSONL trace schema. The scenario contract supports loading a scene, advancing fixed frames, calling supported methods and reading or writing properties on publicly reachable objects/resources, holding returned values in scenario-local variables including alias assignments, invoking supported built-in container methods, requesting snapshots, and expecting diagnostics. Steps for signals and timers are part of the schema and fail explicitly until later tickets implement them. Checked-in goldens are generated from the pinned upstream Godot commit with recorded provenance; normal tests compare offline, and regeneration is an explicit command that requires the oracle binary.

**Blocked by:** 01 (Headless walking skeleton)

**Status:** resolved

- [x] The walking-skeleton scenario produces equivalent normalized traces on Bloodot and the pinned upstream Godot oracle, with object references normalized to node paths or scenario-local labels.
- [x] The scenario runner supports the declared action vocabulary, rejects unknown actions and unsupported schema versions with diagnostics, and keeps oracle-only driving code out of the runtime packages.
- [x] Trace schema versioning and field normalization are documented and covered by tests; raw pointers, allocation addresses, absolute host paths, and generation counters never appear.
- [x] Goldens carry the pinned Godot commit and fixture provenance; normal `blood test` runs without the oracle binary or network access; golden regeneration is explicit and tampering with a golden fails comparison.
- [x] The conformance harness is a test-only package and its process capability is isolated from the engine runtime.

## Comments

- Resolved on `integration/godot-stage-1`: `runtime/scenario.blood` executes the documented action vocabulary, `conformance/oracle/oracle_driver.gd` drives the pinned Godot oracle, and `conformance/cases.json` + `conformance/goldens/` record normalized traces with scenario/fixture hashes and pinned commit/version/version-string provenance. Offline tests require no oracle; `--oracle` regenerates explicitly and `--verify` passes all 26 cases against `4.9.dev.custom_build.b729a56c8`.
- Follow-up completed: `wait_signal` now advances fixed-fps frames until a `watch_signal` label emits again, matching Bloodot and oracle traces in `timer-behavior`, with unwatched labels reported as `scenario.argument_invalid`.
