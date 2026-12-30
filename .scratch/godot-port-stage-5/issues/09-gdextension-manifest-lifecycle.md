# 09: GDExtension manifest, library/dependency selection, and lifecycle subset

**What to build:** Godot-compatible `.gdextension` manifest/config parsing, writing, validation, and extension management subset: configuration tags, compatibility bounds, library tag matching/autodetect prefix, dependencies, icons, extension list config, `GDExtension`/`GDExtensionManager` reflection/lifecycle, and explicit stable diagnostics where native GDExtension shared-library ABI execution is outside the supported Stage 5 subset.

**Blocked by:** 08 (Platform target profiles and feature-tag resolution)

**Status:** resolved

- [x] Pure/runtime parser-writer-validator handles Godot 4.9 `.gdextension` ConfigFile documents: `[configuration]` (`entry_symbol`, `compatibility_minimum`/`maximum`, `reloadable`, `autodetect_library_prefix`, `include_tags`, `exclude_tags`), `[libraries]`, `[dependencies]`, `[icons]` with tag matching, path resolution, version checks, and stable `gdextension.*` diagnostics/limits.
- [x] Extension discovery/list handling reads/writes `.godot/extension_list.cfg` where applicable, resolves project extensions deterministically, and integrates with project validation/export manifests without modifying projects during normal runs.
- [x] Public `GDExtension`/`GDExtensionManager` reflection and lifecycle expose load/reload/unload/status/loaded-extension queries and status signals with Godot-compatible property/method behavior through the shared binding layer.
- [x] Native shared-library GDExtension binary ABI execution is explicitly unsupported: selecting a native library reports stable `gdextension.*` unsupported diagnostics and honest failed/unsupported status rather than claiming the extension loaded; supported manifest/config/lifecycle/reflection behavior remains testable and documented.
- [x] Focused fixtures/tests cover valid/invalid manifests, tag/autodetect dependency/icon selection, extension-list lifecycle, manager status/signals/reflection, unsupported native ABI diagnostics, project immutability, and deterministic behavior.
- [x] Metadata/supported-surface/provenance/docs/CLI/scenario entries are added additively; existing Stage 1/2/3/4 tests, scenarios, goldens, provenance checks, and package capability/FFI boundaries remain valid.

## Comments

Resolved by merged ticket 09 (`14abb72`); GDExtension package, CLI lifecycle/validation, scenarios, goldens, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
