# Bloodot Stage 6: Release-Ready Supported-Subset Runtime

Status: ready-for-agent

## Problem Statement

Stages 1 through 5 completed a deterministic Godot 4.9-compatible runtime, script engine, gameplay subsystems, authoring core, import/export pipeline, and delivery metadata. The merged Stage 5 tip passes 608/608 offline tests, 276 release conformance cases, and 162 oracle-derived plus 114 Bloodot-only verification cases on macOS arm64. It is still not release-ready for real projects:

- The supported surface is deliberately narrow: `bloodot capabilities` reports 223 supported ClassDB classes and 778 unclaimed classes, plus 4,366 unsupported direct-member entries across supported classes.
- Every Linux x64 gate remains unexecuted/unverified.
- The first nine gathered official Godot demo projects (pinned `godot-demo-projects` commit `64e8cd6dd1495acf1dfa1461d632b9b18abeab0e`; see `corpus/manifest.json`) all fail before loading their main scene: unsupported standard `project.godot` settings, unsupported InputMap joypad event objects, rejected `.tscn` `unique_id` node attributes, unsupported script host classes (`ResourceLoader`, `FileAccess`, `OS`, `JSON`, `ProjectSettings`, `Engine`), and one GDScript parser gap (`for action: StringName in ...`).
- The current supported-surface policy does not distinguish "this project setting is harmless metadata for a non-observable engine preference" from "this API/feature is unsupported"; real projects fail on the former as if they used the latter.

A release needs a defined product bar, target platforms, and an executable compatibility corpus rather than open-ended feature accumulation.

## Solution

Define Bloodot 1.0 as a **release-ready supported-subset Godot 4.9 runtime and authoring/delivery CLI**, not a full drop-in replacement for the interactive Godot editor. The 1.0 contract is:

- **Verified release targets:** macOS arm64 and Linux x86_64. Both must pass the offline tier-one gate, release builds, and release conformance before 1.0. macOS arm64 additionally requires an executed live-display/windowed smoke run; Linux x86_64 must execute its tier-one gate in a Linux environment and records live-display results honestly (unexecuted display smoke is recorded as unverified, not claimed).
- **Modeled-only targets:** Windows x86_64, Linux arm64, macOS x86_64/universal, Web, and mobile remain metadata-only in 1.0. No executable release claim is made for them.
- **Primary compatibility gate:** the checked-in real-project corpus (`corpus/`) is split into P0 must-pass projects and P1 classification projects:
  - **P0 must-pass:** `pong`, `dodge-the-creeps`, `kinematic-character-3d`, `input-mapping`, `autoload`, and `serialization`. Each must pass `bloodot project validate` and run headlessly for at least 5 fixed frames with exit code 0, deterministic repeated traces, and byte-identical project trees on both macOS arm64 and Linux x86_64.
  - **P1 clean-classification:** `control-gallery`, `os-test`, and `multiplayer-pong`. Each must load/validate past generic project/scene/syntax errors and fail at the first genuinely unsupported feature with a stable documented diagnostic and exit status 3, rather than failing on an unrelated setting, unique-id attribute, or parser gap. P1 features may remain unsupported in 1.0 where documented.
- **Compatibility policy:** standard project settings that do not affect supported runtime semantics are accepted with configured values preserved; behavior-selecting engine preferences (renderer, vsync, stretch scale mode, physics engine/interpolation) are accepted only with an explicit `project_setting_normalized` trace event recording the original value, effective value, and reason, or fail with `project.setting_unsupported` when behavior cannot be represented; unsupported script/class/member/feature use fails at use with a stable `*.unsupported` diagnostic. Standard `.tscn` attributes and common ProjectSettings/InputMap metadata must not block loading of otherwise supported projects.
- **Script host surface for 1.0:** the P0 corpus needs deterministic, isolated `FileAccess`, `DirAccess` (minimal project/user paths), `JSON`, `ConfigFile` load/save/value access, `ResourceLoader.load/exists`, `ProjectSettings` queries/globalize, `OS` read-only host queries used by P0, and basic `InputMap`/`InputEvent` script APIs. Writes stay confined to explicit `user://`/authorized paths and never mutate `res://` projects.
- **Scene/script surface for 1.0:** P0 projects need `ColorRect`, `AnimatedSprite2D`/`SpriteFrames`, the InputMap/InputEvent runtime APIs used for key remapping, `Node`/`Control` APIs such as `get_viewport_rect`, `SceneTree` calls used by P0 (`call_group`, `create_timer`, `reload_current_scene`, scene switching, `quit`), and GDScript typed loop variables. The exact supported list remains driven by `metadata/supported_surface.json` and evidence, not prose.
- **Release deliverables:** reproducible release binaries and existing PCK/export/import/editor CLI workflows on both verified targets; unsigned archives are the 1.0 baseline (signing, notarization, installers, AES/delta packs, and platform SDK packaging remain out of scope). Provenance/licensing records cover the corpus and new fixtures; `THIRD_PARTY_NOTICES.md` and capability/provenance metadata are updated.

## User Stories

1. As a game developer, I want a standard Godot project with common display/rendering/physics settings and joypad/keyboard InputMap definitions to pass `bloodot project validate` without failing on metadata unrelated to the supported runtime subset.
2. As a game developer, I want harmless engine preference settings to be accepted or explicitly normalized with a trace diagnostic rather than silently approximated or reported as missing features.
3. As a game developer, I want `.tscn` files containing current Godot node attributes such as `unique_id` to load and save deterministically in Bloodot and remain loadable by the pinned Godot oracle.
4. As a game developer, I want common GDScript syntax used by real projects, including typed loop variables, to parse and compile with accurate file/line diagnostics.
5. As a game developer, I want `FileAccess`/`DirAccess` to read/write `user://` and explicitly permitted files deterministically without modifying `res://` projects.
6. As a game developer, I want `JSON`, `ConfigFile`, and `ResourceLoader` load/save/query behavior to match Godot's observable public API for P0 projects.
7. As a game developer, I want P0 scripts to use `ProjectSettings` queries, `OS` host queries, and `Engine` version/architecture queries without unsupported-class failures.
8. As a game developer, I want key-remapping workflows to use `InputMap.get_actions`, `action_get_events`, `action_add_event`, `action_erase_events`, and `InputEvent.as_text` with supported input event classes.
9. As a game developer, I want `ColorRect`, `AnimatedSprite2D`/`SpriteFrames`, basic `Control`/`Node2D` queries, and the `SceneTree` calls used by P0 games to work headlessly and windowed where applicable.
10. As a game developer, I want the six P0 demo projects to validate and run end-to-end on both macOS arm64 and Linux x86_64 with deterministic traces and unchanged project trees.
11. As a game developer, I want P1 projects (`control-gallery`, `os-test`, `multiplayer-pong`) to fail at the first truly unsupported feature with stable diagnostics rather than unrelated parse/setting errors.
12. As a maintainer, I want `run-corpus.sh` to provide repeatable strict and settings-probe reports for the corpus on any tier-one host.
13. As a maintainer, I want the P0 corpus gate integrated into the release/tier-one workflow so release claims cannot regress on real projects.
14. As a maintainer, I want a Linux x86_64 tier-one run executed and recorded honestly, with macOS arm64 live-display smoke and Linux display verification recorded separately.
15. As a maintainer, I want the new classes/members/diagnostics/project settings covered by metadata, capability evidence, provenance, and oracle/runtime conformance cases where the pinned oracle supports the public behavior.
16. As a maintainer, I want the corpus pinned to an upstream commit with MIT license/attribution and exclusions documented.
17. As a maintainer, I want release documentation to state the supported subset, verified targets, known divergences, corpus status, and out-of-scope areas honestly.

## Implementation Decisions

### Release bar and targets

- Bloodot 1.0 is a supported-subset runtime; full Godot feature parity is not the bar. The bar is: existing Stage 1–5 gates stay green, P0 corpus passes on both verified targets, P1 corpus classifies cleanly, both tier-one gates execute offline with recorded results, and macOS arm64 live-display smoke is executed (Linux display smoke recorded if executed, otherwise explicitly unverified).
- macOS arm64 and Linux x86_64 are the only release targets in Stage 6. Target profiles continue to model other platforms for validation/metadata, but release docs and artifacts make no executable claim for untargeted platforms.
- Release artifacts are reproducible unsigned binaries/archives plus existing export bundles; signing/notarization/installers/platform SDK packaging are post-1.0.

### Project settings, InputMap, and scene formats

- Project settings parsing accepts standard Godot settings and sections that are metadata-only for the supported runtime subset, including display/stretch/vsync, renderer/rendering-method/quality, shadow/AA/anisotropic filters, physics engine/interpolation settings, and standard debug/application feature tags. Settings that imply non-default observable behavior are either implemented or normalized with an explicit trace event; no silent approximation of observable semantics.
- `project.setting_unsupported` is reserved for settings that actually select unsupported behavior or cannot be represented; it must not reject a standard demo project's benign environment configuration at startup.
- InputMap project parsing accepts keyboard, mouse, and joypad `InputEvent` object definitions used by P0/P1 projects. Joypad event definitions are reflected/parsed even if live device input remains bounded to the supported input surface.
- `.tscn`/`.tres` parsing accepts and preserves current Godot node attributes such as `unique_id`; unsupported future attributes still fail explicitly. Scene writers round-trip preserved attributes where representable.

### Scripting and runtime surface

- GDScript parser/analyzer/compiler covers P0 corpus syntax including typed `for` loop variables (`for x: Type in expr`), with accurate file/line diagnostics and no regressions to existing parser/oracle tests.
- Add script-facing classes/APIs needed by P0: `FileAccess` (open/file_exists/get_var/store_var/get_line/put_string/close/close-after-use semantics; `READ`/`WRITE`/`READ_WRITE` modes), minimal `DirAccess` for project/user paths, `JSON` (parse/stringify and data `parse_string`/`stringify` semantics as supported), `ConfigFile` load/save/set_value/get_value, `ResourceLoader.load/exists`, `ProjectSettings.get_setting/globalize_path` (plus supported queries), `OS` read-only queries used by P0 (`has_feature`, `get_name`, environment/platform queries where needed), and `Engine` version/architecture queries.
- Host I/O remains sandboxed: `res://` is read-only in runtime/scenario runs; `user://` maps to the isolated per-run user directory; explicit CLI flags keep caches/traces/captures outside projects. All path handling rejects traversal/invalid schemes with stable diagnostics and bounded limits.
- Runtime surface additions for P0 include `ColorRect`, `AnimatedSprite2D`/`SpriteFrames`, `InputMap` action-event script APIs, `InputEvent.as_text`, `Node`/`CanvasItem` queries (`get_viewport_rect`), `SceneTree` group/scene-transition/timer/quit APIs, and basic `Control`/`Node` members documented in the corpus issues. Each addition follows the existing supported-surface binding, reflection, metadata, and evidence pattern.
- P1 missing surface (broad UI widgets/containers such as `RichTextLabel`, `Tree`/`TreeItem`, `GraphEdit`, `CodeEdit`, `TextEdit`, `ItemList`, `TabContainer`, `ProgressBar`, `LinkButton`, `CheckBox`, `CheckButton`, `SpinBox`, `OptionButton`, `MenuButton`, `HSlider`, `HSplitContainer`/`VSplitContainer`; `DisplayServer`/`RenderingServer`/`Time`/full `OS`; `ENetMultiplayerPeer`/`ENetConnection` and real transports) is explicitly inventoried and may remain unsupported with documented diagnostics in 1.0.

### Corpus and gates

- The corpus lives under stable checked-in `corpus/` with `manifest.json` recording upstream repository/commit, license, exclusions, project source paths, READMEs, and P0/P1 priority/focus. `corpus/LICENSE.md` carries the upstream MIT notice. Screenshots and VCS/editor caches are excluded; everything needed to validate/run remains.
- `scripts/run-corpus.sh` is the repeatable runner and release gate: strict mode runs the untouched project (`project validate` and headless `run --quit-after 5 --fixed-fps 60 --seed 0`), probe mode copies the project and iteratively strips only settings reported as `project.setting_unsupported` to expose the next blocker (diagnostic only), and both record exit status, first diagnostic, trace line count, project-tree immutability, and deterministic repeat traces. `--gate` enforces the P0/P1 contract, metadata, and checked-in report freshness.
- `scripts/surface-gaps.sh` reports unsupported ClassDB classes and member tokens referenced by the corpus using `bloodot capabilities` and source scanning, recording project counts, total occurrences, and per-project evidence. Member-token results are a ranking heuristic, not type-resolved call analysis; documented failures remain the primary compatibility evidence. The checked-in `.scratch/godot-port-stage-6/post-1.0-inventory.json` is verified fresh by `scripts/tier-one.sh`.
- The Stage 6 release gate extends the offline tier-one script with a P0 corpus validate/run/determinism/immutability check; P1 projects must produce documented clean-unsupported classifications. The corpus runner itself must not require network access or the oracle binary.
- Existing Stage 1–5 scenarios, goldens, captures, metadata, provenance, and tier-one checks remain valid. New fixtures/cases/goldens follow existing provenance conventions (oracle-derived where the pinned oracle supports the same public behavior; `bloodot-runtime` where multi-peer/virtual or host-specific).

## Testing Decisions

A good test observes externally visible behavior: CLI exit statuses and diagnostics, trace event streams, deterministic repeated-run bytes, project-tree hashes, script/class behavior, and oracle comparisons on public APIs. Tests must not assert private parser helper shapes, internal tables, or incidental host wording.

- **Corpus gate:** `scripts/run-corpus.sh --gate` must produce the same strict/probe classification for unchanged projects, detect project mutation, and run in seconds per project without network. P0 corpus projects must validate and run headlessly on the verified macOS arm64 target (Linux x86_64 remains unverified until issue 09); P1 projects must fail cleanly at the documented unsupported boundary.
- **Project/scene format tests:** pure and CLI tests cover accepted/normalized standard settings, `project.setting_unsupported` boundaries, InputMap joypad/keyboard/mouse parsing, `.tscn` `unique_id` load/save round-trip, and pinned-oracle loadability.
- **GDScript/runtime tests:** add pure/scenario tests for typed loop variables, host I/O sandboxing (`res://` read-only, `user://` isolated, traversal rejected), JSON/ConfigFile round-trips, ResourceLoader load/exists, ProjectSettings/OS/Engine queries, InputMap/InputEvent APIs, ColorRect/AnimatedSprite2D, and SceneTree calls. Add oracle-derived cases where the pinned oracle can execute the same public API; otherwise label `bloodot-runtime`.
- **Metadata/provenance tests:** every new supported class/member/diagnostic/limit has linked evidence; unsupported surface inventories remain honest; corpus provenance/licensing is recorded and checked for unlabeled/stale entries. Do not weaken `blood check`, `blood lint`, surface, or provenance gates.
- **Release gates:** `blood check`, `blood lint` (0 findings), full `BLOOD_NO_VERDICT_CACHE=1 blood test`, release builds, `--verify-release`, tier-one on macOS arm64 and Linux x86_64, corpus P0 gate on both, and full pinned-oracle verification with exact oracle-derived vs Bloodot-only counts recorded on the merged tip. macOS arm64 live-display smoke is executed; Linux display smoke is recorded only if actually run.

## Out of Scope

- Full interactive GUI editor shell, LSP/completion, debugger/profiler UI, live reload, `@tool` execution, asset library, and interactive project manager UI.
- Native GDExtension shared-library ABI execution, C#/.NET and other language runtimes, plugin ecosystems.
- Real network sockets/transports (`ENetMultiplayerPeer`, WebSocket/TCP/UDP/TLS/HTTP) and live cross-machine multiplayer; deterministic virtual multiplayer remains the supported test seam. P1 `multiplayer-pong` only needs clean unsupported classification.
- Advanced GPU/3D renderer parity, high-end environment effects, GPU compute/advanced shaders; full Jolt physics behavior and physics-interpolation parity beyond accepting/normalizing engine-selection settings; advanced navigation, animation, tilemap, particle, glTF, font/RTL, and audio-effect parity not required by the P0 corpus.
- Complete UI widget/theme ecosystem beyond P0 corpus needs (P1 `control-gallery` remains a classification/inventory input, not a 1.0 must-pass project).
- Full OS/DisplayServer/RenderingServer/Time host surface; `os-test` remains a P1 classification/inventory input.
- Platforms beyond macOS arm64 and Linux x86_64 runtime execution; code signing, notarization, installers, platform SDK packaging, AES PCK encryption, delta/sparse packs, and mobile/console/web support.
- Bug-for-bug undocumented engine internals and arbitrary Godot C++ diagnostics.

## Further Notes

- **Final evidence.** `compatibility-report.md` records the final Stage 6 corpus status, supported subset, normalizations, and post-1.0 inventory; `issues/` contains the ranked follow-up tickets derived from strict failures, the settings-probe layer, and unsupported surface usage. Re-run `scripts/run-corpus.sh --gate` after each slice lands and update the report and `corpus/report.json`.
- **Ranking rationale.** P0 blockers are ordered by how many corpus projects and gates they block: project/InputMap parsing first, then scene-format `unique_id`, GDScript syntax, host I/O/serialization, script globals, InputMap/InputEvent runtime APIs, 2D/UI/SceneTree primitives, corpus release-gate integration/docs, and finally the Linux x86_64 execution gate. P1 inventory and post-1.0 transports/UI/OS work follow.
- **Supported surface remains live.** Exact classes, members, signatures, diagnostics, limits, and evidence stay in `metadata/supported_surface.json`, generated metadata, `bloodot capabilities`, and tests; this spec and README summarize guarantees and limitations without duplicating exhaustive API lists.
- **Strictness boundary.** Standard project metadata must not fail startup; genuinely unsupported behavior fails at use with stable diagnostics/exit statuses; malformed inputs fail transactionally; no silent approximations of observable behavior.
- **Corpus licensing.** The corpus is sourced from `godot-demo-projects` under the MIT license (`corpus/LICENSE.md`), pinned in `corpus/manifest.json`; copied demos retain their upstream READMEs, the corpus root carries the upstream MIT notice, and exclusions (`screenshots/`, `.git/`, `.godot/`) are recorded so the corpus stays small and deterministic.
- **Platform honesty.** A green macOS arm64 run does not close Linux x86_64; Linux gate results must come from an executed Linux run, and display smoke results are recorded per platform rather than inferred.
