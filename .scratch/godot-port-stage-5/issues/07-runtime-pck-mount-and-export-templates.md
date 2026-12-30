# 07: Runtime PCK mount and export template bundles

**What to build:** Read-only PCK mounting for runtime/scenario execution via `--main-pack`, plus export template descriptors/validation and self-contained bundle assembly. Packs must supply `res://` project settings/resources/scripts/binaries to `bloodot run`/`scenario` with normal isolated user/cache/capture paths and project immutability; template bundles must validate target/version/feature metadata and fail explicitly on mismatch/tamper/unsupported targets.

**Blocked by:** 06 (Export presets, export manifests, and PCK v4 codec)

**Status:** resolved

- [x] Runtime VFS/pack layer mounts supported PCK v4 files read-only via `--main-pack <pck>` (and documented option forms) for `run`/`scenario`, resolving `res://` project settings, main scene, scripts, resources, remaps, and binary assets with duplicate/missing/corrupt/unsupported diagnostics and bounded limits.
- [x] Running a pack produces the same observable trace/state as running the equivalent directory project; user/cache/capture/trace outputs stay outside the pack and project; repeated runs are byte-identical and project/pack files remain unchanged.
- [x] Export template descriptor/archive model validates platform target, architecture, feature tags, runtime version/compatibility, entry metadata, and digests, rejecting malformed/unsupported/mismatched templates with stable `template.*`/`platform.*` diagnostics.
- [x] `bloodot export --template <template>` (or documented equivalent) assembles a deliverable bundle containing validated template/runtime metadata plus pack/manifest, or an explicit unsupported diagnostic where a target cannot be safely packaged; bundle validation/readback is deterministic and transactional.
- [x] Scenario/CLI tests cover `--main-pack` runs of Bloodot-exported packs, oracle-written packs where supported, project trace parity, template/bundle validation/mismatch/tamper, unsupported targets/features, immutability, and determinism with honest oracle/runtime provenance labels.
- [x] CLI usage/help, metadata/surface/provenance/docs, fixture/golden/case entries are additive; existing Stage 1/2/3/4 tests, scenarios, goldens, provenance checks, and package capability/FFI boundaries remain valid.

## Comments

**Resolved.** `runtime/pack_mount.blood` and `export/templates.blood` provide read-only `--main-pack` mounting for `run`/`scenario` and validated template/bundle assembly. Added `fixtures/stage5-pack/game.pck` (deterministic Bloodot PCK writer output; PCK writer oracle parity remains covered by `stage5-pck-packer`), registered `stage5-pack-mount` as an honest Bloodot-only runtime golden (`main_pack` recorded; oracle generation rejects `main_pack`), extended conformance metadata/provenance for `main_pack`, and added `export/templates_tests.blood` / `runtime/export_template_tests.blood` covering archive/bundle validation/tamper diagnostics, `run`/`scenario --main-pack` trace parity, repeated-run determinism, fixture/pack immutability, and CLI exit statuses. `metadata/export_templates_surface.json` and supported-surface entries cover formats, flags, limits, and `template.*`/`bundle.*`/`pck.*` diagnostics. Full gates passed on macOS arm64.
