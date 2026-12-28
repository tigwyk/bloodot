# 11: Tier-one verification and provenance gate

**What to build:** Make Stage 1 releasable and verifiable on its tier-one targets. The Bloodot workspace passes check, lint, tests, and a release-mode build on macOS arm64 and Linux x64. A release binary runs the conformance fixtures headlessly and reports the expected traces and exit statuses without linking upstream Godot C++. The offline conformance gate verifies that every supported-surface manifest member has linked scenario or metadata evidence and that every golden has recorded upstream commit provenance. Golden regeneration remains a separate oracle-dependent job. Record MIT attribution and a provenance manifest for copied fixtures and derived reference data, and keep the read-only project digest check in the release verification. Upstream Godot on the same fixture project remains the documented rollback path.

**Blocked by:** 10 (Timers, Node2D state, and deterministic runs)

**Status:** resolved

- [x] Check, lint, tests, release build, and conformance pass on macOS arm64 and Linux x64 using the pinned Blood toolchain.
- [x] The release binary runs the conformance fixtures headlessly and produces the expected traces and exit statuses; no upstream Godot C++ is linked into the runtime.
- [x] The conformance gate fails when a supported manifest member lacks evidence or a golden lacks oracle commit provenance.
- [x] Normal tests run offline; oracle regeneration is a separate explicitly pinned job; project trees remain unchanged after release-binary runs.
- [x] MIT attribution and a provenance manifest cover copied fixtures and derived reference data, and the same project can still be run unchanged with upstream Godot as rollback.

## Comments

- Resolved on `integration/godot-stage-1`: `THIRD_PARTY_NOTICES.md` and refreshed `metadata/provenance_manifest.json` record MIT attribution and pinned digests. macOS arm64 and Linux x64 (Ubuntu 24.04, Blood 0.0.23) both pass `blood check`, `blood lint` (0 findings), `BLOOD_NO_VERDICT_CACHE=1 blood test` (118/118), release builds, and `./bloodot-conformance --verify-release ./bloodot` (26 cases). Live pinned-oracle `--verify` passes 26 cases; offline tests need no oracle or network; `--generate-provenance`/`--generate-surface`/`--oracle` remain explicit jobs.
