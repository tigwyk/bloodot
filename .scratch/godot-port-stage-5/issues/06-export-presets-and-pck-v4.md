# 06: Export presets, export manifests, and PCK v4 codec

**What to build:** The export core: Godot `export_presets.cfg` parsing/writing and preset/platform resolution, deterministic export file manifests with include/exclude filters, feature tags, dependencies, remaps, UIDs, and project settings, plus a Godot-compatible PCK format v4 writer/reader and public `PCKPacker` class through the shared binding layer. `bloodot export --pack <file>` writes validated packs transactionally; packs must be readable by pinned Godot (`--main-pack`) and Godot-written packs readable by Bloodot.

**Blocked by:** 05 (Asset import pipeline, `.import` metadata, and deterministic reports)

**Status:** resolved

- [x] Pure package (`bloodot.export`) parses/writes/validates `export_presets.cfg` (preset name/platform/runnable/export path/include/exclude filters/custom features/supported options) and resolves a selected preset with stable `export.*` diagnostics and bounded limits.
- [x] Deterministic export file manifest builder selects project settings/main scene/resources/scripts/imported assets/remaps/UID metadata/extensions applying include/exclude globs, feature tags, dependency closure, and canonical path ordering; unsupported features/options fail explicitly.
- [x] Godot PCK v4 writer/reader implements header magic/version/engine version/flags/file base/directory offset/reserved fields/alignment/path table/MD5/offset/size/flags for supported uncompressed/unencrypted packs with deterministic output, validation, and explicit unsupported diagnostics for encryption/delta/sparse features.
- [x] Public `PCKPacker` class reflection/binding exposes `pck_start`, `add_file`, `add_file_from_buffer`, `add_file_removal`, and `flush` with Godot-compatible argument/return behavior, per-file MD5/alignment/path normalization, readback verification, and stable diagnostics.
- [x] `bloodot export --pack <file>` writes transactional PCK output and rejects malformed presets/missing files/unsupported options/limits without partial output; PCK interoperability is verified by loading/running a Bloodot-written pack with the pinned Godot oracle and reading an oracle-written pack with Bloodot, with honest labels for any non-oracle path.
- [x] Focused pure/conformance tests cover presets, filters/manifests, PCK round-trip/error/limits, `PCKPacker` reflection, transactional failure, determinism, and fixture immutability; CLI/metadata/surface/provenance/docs are additive and all Stage 1/2/3/4 tests/goldens/boundaries remain valid.

## Comments

Resolved by merged ticket 06 (`0f36bbb`); export presets/manifests/PCK codec, PCKPacker binding, scenarios, goldens, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
