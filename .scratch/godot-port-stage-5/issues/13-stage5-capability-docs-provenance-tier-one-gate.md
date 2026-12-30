# 13: Stage 5 capability, documentation, provenance, and tier-one gate

**What to build:** The releasable and auditable Stage 5 close-out. Capability reports and supported-surface evidence cover every Stage 5 class/member/value/resource/format/flag/diagnostic/limit; documentation explains supported authoring/delivery workflows, limits, known divergences, and out-of-scope areas; provenance/licensing checks cover all derived fixtures/assets/goldens/generated metadata; and tier-one gates verify executed platform results honestly with a clean tree.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11, 12 (all Stage 5 implementation tickets)

**Status:** partial

- [ ] Generated capability report and supported-surface manifest accurately list Stage 5 classes, members, built-ins, resource formats, flags, diagnostics, and limits with linked scenario/golden/capture/metadata evidence and source hashes.
- [ ] Documentation covers project manager, editor core/CLI/scenario actions, text writers/round-trip, import pipeline, export presets/PCK/runtime `--main-pack`, export templates, platform targets/feature tags, GDExtension supported subset/limitations, deterministic networking/multiplayer, localization, scenario actions, trace events, diagnostics/exit statuses, deterministic limits, known divergences, and out-of-scope areas.
- [ ] Provenance/licensing records origin, upstream commit/version, generator, license/MIT attribution, and digest for every derived fixture, asset, capture, golden, and generated metadata artifact; checks reject stale/missing/unlabeled entries.
- [ ] `blood check`, `blood lint`, full offline `BLOOD_NO_VERDICT_CACHE=1 blood test`, release builds, `--verify-release`, deterministic repeated-run checks, fixture immutability, cache isolation/concurrency/corruption, and package capability/FFI boundaries pass on the executed tier-one platform(s), with actual macOS arm64 and Linux x64 gate results recorded honestly (unexecuted gates recorded as unverified, not claimed).
- [ ] CLI/exit-status contract, unsupported/limit diagnostics, explicit oracle regeneration/verification, optional live display/GPU/network smoke documentation, clean working tree, and preserved Stage 1/2/3/4 scenarios/goldens are verified and recorded.
- [ ] Full pinned-oracle verification runs on the merged Stage 5 tip and records exact oracle-derived vs Bloodot-only counts; known Partial/limitation notes are recorded accurately in the ticket tracker and README.

## Comments

**Partial.** Executed on macOS arm64 2026-12-30: `blood check`, `blood lint` (0 findings), full `BLOOD_NO_VERDICT_CACHE=1 blood test` (600/600), release builds, metadata freshness, package FFI/capability checks, `--verify-release` (269 cases), determinism/isolation checks, and `scripts/tier-one.sh` (`tier-one: ok (Darwin arm64)`). Pinned-oracle `--verify` passed: 160 oracle-derived cases against `4.9.dev.custom_build.b729a56c8` and 109 Bloodot-only runtime goldens. README documents Stage 5 workflows, partial notes, and out-of-scope areas. Remaining blockers: tickets 04 (editor CLI/scenario actions), 07 (PCK mount/templates), and 11 (multiplayer/RPC/replication) are Partial with no registered conformance fixtures/goldens/cases and missing supported-surface/provenance entries for their new classes/diagnostics/formats, so capability completeness/provenance claims for those slices are not yet closed; Linux x64 gate remains unexecuted/unverified.
