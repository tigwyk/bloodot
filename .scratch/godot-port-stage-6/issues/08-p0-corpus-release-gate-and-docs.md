# 08: P0 corpus release gate, provenance, and release documentation

**What to build:** Make the compatibility corpus a required offline release gate and document the 1.0 supported subset, verified targets, corpus status, and limitations. Wire the runner into the tier-one/release workflow without requiring network or the oracle binary.

**Blocked by:** 01, 02, 03, 04, 05, 06, 07

**Priority:** P0 — rank 8

**Status:** ready-for-agent

- [ ] Promote/keep the corpus and runner in a stable checked-in location referenced by the release gate; ensure the P0 projects (`pong`, `dodge-the-creeps`, `kinematic-character-3d`, `input-mapping`, `autoload`, `serialization`) pass strict `project validate` and headless `run --quit-after 5 --fixed-fps 60 --seed 0` with exit 0 on macOS arm64 and deterministic repeated traces and unchanged project trees.
- [ ] P1 projects (`control-gallery`, `os-test`, `multiplayer-pong`) meet the clean-classification contract from issue 10 in the gate report; failures are expected to be documented unsupported diagnostics with exit 3, not parser/setting crashes.
- [ ] Extend `scripts/tier-one.sh` (or an equivalent release script invoked by tier-one) with a bounded, offline P0 corpus gate and corpus-report freshness check; failure output names the project and first diagnostic. Keep existing Stage 1–5 gates and counts intact.
- [ ] Add corpus provenance/licensing records: pinned upstream repository/commit, MIT license notice, imported project paths/READMEs, exclusions, and a `THIRD_PARTY_NOTICES.md` entry where required; ensure generated reports do not contain absolute host paths or timestamps.
- [ ] Update `README.md` (and Stage 6 spec/support matrix) with the 1.0 supported-subset definition, verified targets, exact P0/P1 corpus results, known divergences/normalizations (renderer/physics engine/interpolation), and out-of-scope areas. Update `metadata/supported_surface.json`/generated surface and provenance as needed.
- [ ] Add tests/checks that the corpus gate fails if a project mutates, a runner command regresses, or the corpus manifest/commit/license metadata is stale or unlabeled.
