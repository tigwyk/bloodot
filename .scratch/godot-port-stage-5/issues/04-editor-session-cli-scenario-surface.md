# 04: Headless editor session, scenario actions, and trace surface

**What to build:** Runtime integration for the editor core: a deterministic `bloodot editor` headless/batch command session and additive scenario actions/trace events for authoring operations. The surface must drive open/create project, scene/resource operations, undo/redo, validation, and atomic save, emit normalized `authoring.*`/`editor.*` events, and prove that authored scenes/resources load in both Bloodot and the pinned Godot oracle with matching observable state.

**Blocked by:** 02 (Project manager commands and project validation), 03 (Deterministic editor document core, mutations, and undo/redo)

**Status:** resolved

- [x] `bloodot editor` CLI/session supports deterministic open/create/apply command sequence/undo/redo/validate/save/inspect operations with documented options, stable exit statuses, and no hidden writes outside explicit save/create operations.
- [x] Additive scenario actions expose editor operations (project/scene/resource open+create, node/property/resource/connection/script mutations, undo/redo, validation, save, inspect) within scenario schema `1`, with normalized `authoring.*`/`editor.*` trace events and deterministic ordering.
- [x] Authored `.tscn`/`.tres`/`project.godot` outputs from CLI and scenario runs load in Bloodot and the pinned Godot oracle; oracle-verified scenario(s) compare observable state/trace and authoring golden(s) record honest provenance.
- [x] Editor operations, undo/redo, validation failures, atomic save rollback, malformed inputs, unsupported constructs, and deterministic limits are covered by focused runtime/scenario tests and golden/diagnostic fixtures.
- [x] Non-writing operations leave project files byte-for-byte unchanged; explicit saves are isolated/transactional; repeated runs are byte-identical; scenario actions/trace events are documented.
- [x] CLI usage/help, metadata/supported-surface/provenance, README/docs, and fixture/golden/case entries are updated additively; existing Stage 1/2/3/4 tests, scenarios, goldens, captures, and package boundaries remain valid.

## Comments

**Resolved.** `runtime/editor_cli.blood` provides schema-1 JSON command batches (`{"schema":1,"commands":[...]}`) for `bloodot editor --path --commands [--out]`, `--authoring-dir` isolation for scenario saves, and `editor_*` scenario actions/trace events. Added `fixtures/stage5-editor/` and `fixtures/stage5-editor-authored/` (authored output matches `bloodot editor` saves), registered `stage5-editor-authored` (oracle-derived; pinned Godot loads the authored files) and `stage5-editor-actions` (Bloodot-only runtime golden), plus `runtime/editor_cli_tests.blood` and `metadata/editor_surface.json`/supported-surface entries. Surface/provenance regenerated; full gates passed on macOS arm64 (608/608 tests, 276 release cases, 162 oracle + 114 Bloodot-only verification cases).
