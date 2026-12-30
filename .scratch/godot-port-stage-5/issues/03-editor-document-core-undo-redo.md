# 03: Deterministic editor document core, mutations, and undo/redo

**What to build:** The pure `bloodot.editor` package owning in-memory project/scene/resource authoring documents: open/create/save through the text writers, node operations (add/remove/rename/reparent/reorder/type/ownership/unique name), property edits, ext/subresource and connection edits, script attachment/clearing, validation, dirty-state tracking, deterministic command history with exact undo/redo, and atomic/transactional save/rollback. No host capabilities or FFI; runtime supplies filesystem operations.

**Blocked by:** 01 (Text document writers and round-trip fidelity)

**Status:** resolved

- [x] Pure `bloodot.editor` document model loads/saves supported project settings, scenes, and text resources through `bloodot.formats`; represents node tree structure, types, properties, owners, unique names, ext/subresources, connections, and attached scripts with validation.
- [x] Deterministic mutation commands cover scene creation, node add/remove/rename/reparent/reorder, property set/clear with Godot-compatible value conversion, ext/subresource add/remove/update, connection add/remove, and script attach/clear; invalid mutations fail without changing state.
- [x] Undo/redo command history is deterministic, bounded, and exact for supported operations; sessions track per-document/project dirty state and expose deterministic snapshots/validation results.
- [x] Save is atomic/transactional via temporary files + rename with rollback and validation-before-commit; failed serialization/validation leaves previous files intact and reports stable `editor.*`/`author.*` diagnostics; save preserves UIDs and unrelated content.
- [x] Focused pure unit tests cover every mutation, undo/redo inverses, dirty state, validation, round-trip save/load, atomic rollback, malformed/unsupported operations, and deterministic limits without host filesystem capabilities.
- [x] `bloodot.editor` package is registered in `workspace.blood` with `caps: []` and no FFI; metadata/surface/provenance/docs are updated additively and all existing Stage 1/2/3/4 tests, scenarios, goldens, provenance checks, and package boundaries remain valid.

## Comments

Resolved by merged ticket 03 (`ea507ce`); `editor/` pure package, tests, and `metadata/editor_surface.json` are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
