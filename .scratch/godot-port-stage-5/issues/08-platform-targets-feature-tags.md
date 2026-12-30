# 08: Platform target profiles and feature-tag resolution

**What to build:** Canonical Stage 5 platform-target profiles and Godot feature-tag resolution used by export presets, templates, `.gdextension` library selection, condition files, and runtime capability metadata. Support executable target profiles for verified hosts and metadata/validation-only profiles for modeled targets (for example macOS arm64, Linux x64/arm64, Windows x64, WebAssembly), with explicit unsupported/unverified diagnostics so no target is falsely claimed as runnable.

**Blocked by:** 07 (Runtime PCK mount and export template bundles)

**Status:** resolved

- [x] Pure target-profile registry defines canonical target IDs, OS/architecture/platform feature tags (`pc`, `macos`, `linux`, `windows`, `web`, `arm64`, `x64`, `x86_64`, `wasm32`, debug/release/template tags, etc.), executable/library naming conventions, and support status for each modeled target.
- [x] Feature-tag matching/resolution follows Godot tag-composition/ordering rules and is shared by export preset/template/extension resolution, scenario/runtime capability queries, and condition-file style checks; unknown/malformed tags produce stable diagnostics.
- [x] Export CLI/template selection validates requested target/arch/template/feature compatibility and fails explicitly for unsupported/unverified targets; no fake cross-platform binary or executable is emitted for modeled-only targets.
- [x] Runtime/project integration exposes supported feature tags and target metadata deterministically through reflection/scenario/CLI and records honest support/unverified status in capability metadata/docs.
- [x] Focused tests cover target/feature selection/mismatch/unsupported diagnostics, path/extension rules, export/template integration, and honest platform reporting; macOS host feature-tag behavior is oracle-compared where feasible and other targets are explicitly labeled unverified.
- [x] Metadata/supported-surface/provenance/docs/tests are added additively; existing Stage 1/2/3/4 tests, scenarios, goldens, provenance checks, and package boundaries remain valid.

## Comments

Resolved by merged ticket 08 (`13c2127`); platform package, CLI, scenarios, goldens, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
