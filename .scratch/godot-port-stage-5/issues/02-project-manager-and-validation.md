# 02: Project manager commands and project validation

**What to build:** The `bloodot project` command family and project model: create a valid Godot 4.9 project scaffold transactionally, inspect project settings/resources/scenes/scripts/imports/export metadata, and validate a project read-only with stable diagnostics and exit statuses. `create` must refuse unsafe/non-empty/conflicting targets and write a project that both Bloodot and the pinned Godot oracle can run; `info` and `validate` must never modify project files.

**Blocked by:** 01 (Text document writers and round-trip fidelity)

**Status:** resolved

- [x] `bloodot project create --path <dir>` creates a canonical Godot 4.9 project scaffold (`project.godot`, valid main scene, optional script/template options) through the text writers, with safe path/target checks, deterministic output, atomic/temporary write/rollback on failure, and stable CLI/diagnostic exit statuses.
- [x] `bloodot project info --path <project>` reports deterministic project settings, main scene, resource/script/asset inventory, import/export metadata presence, and validation-relevant configuration as machine-readable output without writing to the project.
- [x] `bloodot project validate --path <project>` checks project settings, main scene, scene/resource references, UIDs, scripts, autoloads/global classes, import/export metadata, and supported feature/settings constraints with stable `project.*`/`author.*` diagnostics and documented exit statuses.
- [x] Malformed/unsupported projects, unsafe paths, missing files, stale/malformed references, and unsupported options fail transactionally without partial project creation and with stable deterministic errors.
- [x] Scenario/CLI conformance fixtures cover a created project round-trip, info/validate success, validation failure cases, project-tree immutability for info/validate, and repeated-run determinism; created projects load and run in Bloodot and the pinned Godot oracle.
- [x] CLI usage/help, metadata/surface/provenance entries, documentation, and focused tests are added additively while preserving all Stage 1/2/3/4 tests, scenarios, goldens, provenance, and package capability/FFI boundaries.

## Comments

Resolved by merged ticket 02 (`4f9b2ed`); project CLI/model, fixtures, cases, goldens, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
