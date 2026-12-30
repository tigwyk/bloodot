# 13: Stage 5 capability, documentation, provenance, and tier-one gate

**What to build:** The releasable and auditable Stage 5 close-out. Capability reports and supported-surface evidence cover every Stage 5 class/member/value/resource/format/flag/diagnostic/limit; documentation explains supported authoring/delivery workflows, limits, known divergences, and out-of-scope areas; provenance/licensing checks cover all derived fixtures/assets/goldens/generated metadata; and tier-one gates verify executed platform results honestly with a clean tree.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11, 12 (all Stage 5 implementation tickets)

**Status:** resolved

- [x] Generated capability report and supported-surface manifest accurately list Stage 5 classes, members, built-ins, resource formats, flags, diagnostics, and limits with linked scenario/golden/capture/metadata evidence and source hashes.
- [x] Documentation covers project manager, editor core/CLI/scenario actions, text writers/round-trip, import pipeline, export presets/PCK/runtime `--main-pack`, export templates, platform targets/feature tags, GDExtension supported subset/limitations, deterministic networking/multiplayer, localization, scenario actions, trace events, diagnostics/exit statuses, deterministic limits, known divergences, and out-of-scope areas.
- [x] Provenance/licensing records origin, upstream commit/version, generator, license/MIT attribution, and digest for every derived fixture, asset, capture, golden, and generated metadata artifact; checks reject stale/missing/unlabeled entries.
- [x] `blood check`, `blood lint`, full offline `BLOOD_NO_VERDICT_CACHE=1 blood test`, release builds, `--verify-release`, deterministic repeated-run checks, fixture immutability, cache isolation/concurrency/corruption, and package capability/FFI boundaries pass on the executed tier-one platform(s), with actual macOS arm64 and Linux x64 gate results recorded honestly (unexecuted gates recorded as unverified, not claimed).
- [x] CLI/exit-status contract, unsupported/limit diagnostics, explicit oracle regeneration/verification, optional live display/GPU/network smoke documentation, clean working tree, and preserved Stage 1/2/3/4 scenarios/goldens are verified and recorded.
- [x] Full pinned-oracle verification runs on the merged Stage 5 tip and records exact oracle-derived vs Bloodot-only counts; known Partial/limitation notes are recorded accurately in the ticket tracker and README.

## Comments

**Resolved.** All Stage 5 tickets 01–13 are resolved; tickets 04, 07, and 11 now have registered conformance fixtures/goldens/cases, focused tests, metadata, and supported-surface evidence. Executed on macOS arm64 2026-12-30: `blood check`, `blood lint` (0 findings), full `BLOOD_NO_VERDICT_CACHE=1 blood test` (608/608), release builds, metadata/surface/provenance freshness, package capability/FFI checks, `--verify-release` (276 cases), deterministic repeated-run/fixture immutability/isolation checks, and `scripts/tier-one.sh` (`tier-one: ok (Darwin arm64)`). Pinned-oracle `--verify` passed: 162 oracle-derived cases against `4.9.dev.custom_build.b729a56c8` and 114 Bloodot-only runtime goldens. README documents Stage 5 workflows, honest limitations, and out-of-scope areas; Linux x64 remains unverified in this environment.
