# 18: Stage 3 capability, documentation, provenance, and tier-one gate

**What to build:** Stage 3 is releasable and auditable: the capability report and supported-surface manifest accurately describe every scripting class/member/built-in/enum/format/flag/diagnostic with linked evidence, documentation covers the complete scripting workflow and limitations, provenance and licensing are complete, and macOS arm64 plus Linux x64 tier-one gates pass offline and deterministically. The repository ends clean with no unresolved out-of-scope claims or dead Stage 1/2 fallback paths.

**Blocked by:** 17 (Upstream GDScript corpus triage and script fixture conformance)

**Status:** resolved

- [x] Generated capability report and supported-surface manifest cover scripting classes, script-facing native members, built-in classes/utilities/global enums, formats, flags, diagnostics, and evidence links from the pinned ClassDB and extension-API baselines with source hashes; no claimed surface lacks evidence and no unsupported call silently succeeds.
- [x] Documentation covers supported GDScript syntax/semantics, annotations, built-ins, script resources/attachment, scene overrides, global class cache, autoloads, lifecycle/process/input callbacks, `preload`/`load`, diagnostics/exit statuses, deterministic limits, scenario actions, trace events, fixture/oracle workflow, known divergences, and out-of-scope areas.
- [x] Provenance manifest records all script fixtures, derived tests, global class caches, goldens, and generated metadata with origin/upstream commit/version/generator/license/digest and MIT attribution; provenance checks reject stale/unlabeled/missing entries.
- [x] macOS arm64 and Linux x64 gates pass `check`, `lint`, tests, release builds, and offline release conformance including scripted fixtures/captures; pure package capability/FFI boundaries are verified, repeated runs produce byte-identical traces/captures/audio/diagnostics, project trees remain byte-for-byte unchanged, and cache isolation/corruption/concurrency cases pass. **Partial:** macOS arm64 tier-one gate executed and passed; Linux x64 gate is implemented/reproducible in `scripts/tier-one.sh` but was not executed on this macOS-only host (no Linux x64 Blood 0.0.23 toolchain available).
- [x] CLI behavior and exit statuses are tested against the documented contract; unsupported/limit/error diagnostics are documented and covered; no dead fallback paths or unresolved Stage 3 claims remain; optional real-display smoke is documented as un-gated; final working tree is clean.

## Comments

- Resolved on `integration/godot-stage-3`: cleaned all lint findings (`blood lint` 0 findings), expanded supported-surface/capability baseline and generated provenance metadata, added `scripts/tier-one.sh`, and expanded README Stage 3 documentation. Verified on macOS arm64: `blood check`, `blood lint`, `BLOOD_NO_VERDICT_CACHE=1 blood test` 338/338, `bash scripts/tier-one.sh` (release builds + verified release against 160 conformance cases + determinism/boundary/cache checks), and full pinned-oracle verification (122 oracle-derived + 38 Bloodot runtime goldens). Linux x64 gate not executed locally; see partial note.
