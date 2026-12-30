# 05: Asset import pipeline, `.import` metadata, and deterministic reports

**What to build:** The deterministic import pipeline: project asset inventory, `.import` ConfigFile parsing/writing/validation, import preset/option resolution, remap/UID/dependency graph, and cache orchestration over the existing image/audio/glTF/font/texture importers. Provide `bloodot import` check/dry-run/rebuild and explicit transactional project metadata write controls; normal runtime/validation remains read-only, and import reports/diagnostics are deterministic.

**Blocked by:** 02 (Project manager commands and project validation)

**Status:** resolved

- [x] Pure/runtime import model discovers project sources/assets under `res://`, parses/writes/validates `.import` metadata, resolves importer presets/options/defaults, UIDs/remaps, and source/import dependencies deterministically.
- [x] Import cache orchestration reuses existing image/audio/glTF/font/texture importers with content-addressed, atomic, corruption-safe isolated cache entries; cache hits/rebuilds/missing sources/malformed metadata produce deterministic reports and stable `import.*` diagnostics.
- [x] `bloodot import` CLI supports deterministic check/dry-run/cache-rebuild and explicit project metadata write mode with safe path/transaction/rollback behavior; default mode never modifies project files and exit statuses follow the Stage 1 contract.
- [x] Dependency graph/report output covers source path, importer type, cache key/status, dependencies, remaps, and errors in a stable machine-readable form; unsupported importers/formats/settings fail explicitly.
- [x] Focused tests/scenarios cover `.import` round-trip, cache hit/rebuild/corruption/concurrency isolation, explicit write/rollback, malformed/unsupported inputs, project-tree immutability, and repeated-run determinism with honest oracle/runtime provenance labels.
- [x] CLI usage/help, metadata/supported-surface/provenance, docs, and fixture/golden/case entries are added additively; existing Stage 1/2/3/4 tests, goldens, provenance checks, and package capability/FFI boundaries remain valid.

## Comments

Resolved by merged ticket 05 (`ade9ad9`); import metadata/pipeline, CLI, scenarios, fixtures, goldens, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
