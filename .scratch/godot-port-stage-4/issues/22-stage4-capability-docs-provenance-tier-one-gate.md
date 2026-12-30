# 22: Stage 4 capability, documentation, provenance, and tier-one gate

**What to build:** The releasable and auditable Stage 4 close-out. Capability reports and supported-surface evidence cover every Stage 4 class/member/value/resource/format/flag/diagnostic; documentation explains supported workflow, limits, known divergences, and out-of-scope areas; provenance/licensing checks cover all derived fixtures/assets; and tier-one gates verify macOS arm64 and Linux x64 results with a clean tree.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07, 08, 09, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21 (all Stage 4 implementation tickets)

**Status:** resolved

- [ ] Generated capability report and supported-surface manifest accurately list Stage 4 classes, members, built-ins, resource formats, flags, diagnostics, and limits with linked scenario/golden/capture or metadata-baseline evidence and source hashes.
- [ ] Documentation covers physics, navigation, animation, tilemaps, UI/themes, text/fonts, particles, 3D rendering, shaders, glTF/import, gameplay helpers, scenario actions, trace/capture events, diagnostics/exit statuses, deterministic limits, known divergences, and out-of-scope areas.
- [ ] Provenance/licensing records origin, upstream commit/version, generator, license/MIT attribution, and digest for every derived fixture, asset, capture, golden, and generated metadata artifact; checks reject stale/missing/unlabeled entries.
- [ ] `blood check`, `blood lint`, full offline `blood test`, release builds, `--verify-release`, deterministic repeated-run checks, fixture immutability, cache isolation/concurrency/corruption, and package capability/FFI boundaries pass on the executed tier-one platform(s), with actual macOS arm64 and Linux x64 gate results recorded honestly (unexecuted gates recorded as unverified, not claimed).
- [ ] CLI/exit-status contract, unsupported/limit diagnostics, explicit oracle regeneration/verification, optional live display/GPU smoke documentation, clean working tree, and preserved Stage 1/2/3 scenarios/goldens are verified and recorded.

## Comments

- 2026-12-30: Initial close-out merged (`6f5e4fbd29`; integration `51e7dd8`, follow-up README oracle record `bd690424`). Initial merged-tree gates: `blood check` ok, `blood lint` 0 findings, full default-timeout tests 484/484, release `--verify-release` 250/250, `scripts/tier-one.sh` ok (Darwin arm64), full pinned-oracle verify 250/250 (155 oracle-derived, 95 Bloodot-only, 0 failures). Linux x64 unverified in this environment; optional live display/GPU smoke documented but not executed.

- 2026-12-30: Post-`code-review` remediation merged (`d7f4b03`, README gate counts `9ebc86e`): added explicit `physics.joint_param_unsupported`/`physics.unsupported_shape_pair` diagnostics and scenarios, `fonts-captures` text/atlas capture case, populated navigation `path_rids`, behavior-oriented shader tests, and README compatibility notes for per-case `font_imported` normalization and Stage 1 binary fixture retargets. Final merged-tree gates: 484 tests passed, 252/252 release cases, full pinned-oracle verify 252/252 (155 oracle-derived, 97 Bloodot-only), `scripts/tier-one.sh` ok on Darwin arm64; Linux x64 remains unverified.
