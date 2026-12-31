# Stage 6 Compatibility Report

Final Stage 6 corpus and release-gate report for branch `integration/godot-stage-6-t08`,
verified on macOS arm64 (`Darwin arm64`) with Blood `0.0.23` and the pinned Godot reference
baseline (`b729a56c899680fdc5093270d727c5c8f31479a9`, `4.9.dev`). Linux x86_64 is not executed
in this environment and remains an unverified target (issue 09).

## Corpus provenance and licensing

- Stable corpus path: `corpus/` (moved from the scratch directory).
- Stable runner: `scripts/run-corpus.sh`; checked-in fresh report: `corpus/report.json`.
- Upstream repository: `https://github.com/godotengine/godot-demo-projects`
- Branch: `master`
- Pinned commit: `64e8cd6dd1495acf1dfa1461d632b9b18abeab0e`
- License: MIT (`corpus/LICENSE.md`; notice in `THIRD_PARTY_NOTICES.md`).
- Exclusions recorded in `corpus/manifest.json`: `screenshots/`, `.git/`, `.godot/`.
- Imported projects retain their upstream READMEs; `corpus/README.md` documents provenance,
  gate usage, and the imported path/readme table.
- `metadata/provenance_manifest.json` records `corpus/LICENSE.md`, `corpus/README.md`,
  `corpus/manifest.json`, and `corpus/report.json` as `corpus_record` entries with the pinned
  commit, MIT license, and digests.
- Generated corpus reports contain no absolute host paths or timestamps; the report uses
  `bloodot_binary: "bloodot"` and normalized `res://` diagnostics.

## Gate contract and checks

`scripts/run-corpus.sh --gate --bloodot <binary> --out <report> --expected-report corpus/report.json`
runs strictly offline:

- Every project is validated (`project validate --path <project>`) and executed headlessly
  (`run --headless --quit-after 5 --fixed-fps 60 --seed 0`) twice with independent fresh
  caches; strict traces must be byte-identical and project tree hashes unchanged.
- **P0 projects** must validate and run with exit 0, produce a trace containing
  `run_started` headless and `run_finished` frames 5, be deterministic, and leave their trees
  unchanged.
- **P1 projects** must fail cleanly with exit 3 at both validate and run, emit a stable
  `bloodot: <code>:` unsupported diagnostic (not a parser/analyzer or project-setting crash),
  and leave no success trace.
- Manifest metadata is checked before execution: schema, pinned repository/commit, MIT license
  file/text, notice entry, exclusions, P0/P1 labels, focus labels, project README records and
  `project.godot` files, no absolute paths/timestamps, and exact P0/P1 project sets.
- Every failure names the offending project and its first diagnostic. Report freshness fails
  when the fresh deterministic report differs from the checked-in `corpus/report.json`.
- The diagnostic settings-probe layer remains in the report (copying a project and removing
  only `project.setting_unsupported` settings); probe results never claim support for the
  unmodified project.
- `scripts/test-corpus-gate.sh <binary>` exercises failure paths: project mutation during a
  run, a regressed `--quit-after` command (trace contract), stale commit metadata, missing
  license label/file, unlabeled project priority, and a stale checked-in report.
- `scripts/tier-one.sh` invokes the full gate with report freshness and the regression checks;
  existing Stage 1–5 gates and counts are unchanged.

## Exact corpus results

| Project | Tier | Validate | Run | Trace lines | Deterministic | Immutable | First diagnostic / result |
| --- | --- | ---: | ---: | ---: | --- | --- | --- |
| `pong` | P0 | 0 | 0 | 60 | yes | yes | pass |
| `dodge-the-creeps` | P0 | 0 | 0 | 36 | yes | yes | pass |
| `kinematic-character-3d` | P0 | 0 | 0 | 81 | yes | yes | pass |
| `input-mapping` | P0 | 0 | 0 | 34 | yes | yes | pass |
| `autoload` | P0 | 0 | 0 | 18 | yes | yes | pass |
| `serialization` | P0 | 0 | 0 | 82 | yes | yes | pass |
| `control-gallery` | P1 | 3 | 3 | 0 | n/a | yes | validate: `project.document_unsupported: document 'res://control_gallery.tscn': node class 'HSplitContainer' is not supported (line 54)`; run: `resource.type_unsupported: subresource type 'CodeHighlighter' is not supported in this stage (line 17)` |
| `os-test` | P1 | 3 | 3 | 0 | n/a | yes | validate: `project.script_unsupported: script 'res://actions.gd' failed validation: Static member "create" is not supported on native class "Image". (line 46)`; run: `script.native_class_unsupported: Native class "Time" is not supported in this stage. (line 105)` |
| `multiplayer-pong` | P1 | 3 | 3 | 0 | n/a | yes | validate: `project.document_unsupported: document 'res://lobby.tscn': node class 'LinkButton' is not supported (line 137)`; run: `script.native_class_unsupported: Native class "LinkButton" is not supported in this stage. (line 14)` |

All nine projects leave their trees unchanged (`immutable: true`). P0 repeated traces are
byte-identical; P1 runs fail before trace creation with clean exit-3 unsupported diagnostics.

Reproduce:

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood build bloodot.runtime.main -o /tmp/bloodot-stage6
scripts/run-corpus.sh --gate --bloodot /tmp/bloodot-stage6 \
  --out /tmp/corpus-report.json --expected-report corpus/report.json
scripts/test-corpus-gate.sh /tmp/bloodot-stage6
```

## 1.0 supported subset

Stage 6 closes the P0 corpus path on the verified macOS arm64 target:

- Project settings, InputMap bindings, unique node IDs, `.tscn`/`.tres`/binary resource
  loading, autoloads, script attachment, and read-only global script classes (with the
  source-scan fallback below).
- GDScript parser/analyzer/compiler/VM corpus surface: typed loops, dictionary key sugar,
  `is` branch narrowing, Node-to-node typed assignments, extension-API member/return
  inference, void-return normalization, coroutines/signals, and bounded budgets.
- Host I/O and globals: sandboxed `FileAccess`, `JSON`, `ConfigFile`, `ResourceLoader`,
  `ProjectSettings`, and the safe `OS` subset.
- Runtime nodes and UI needed by the P0 corpus: `ColorRect`, `SpriteFrames`/
  `AnimatedSprite2D`, `Marker2D`, `VisibleOnScreenNotifier2D`, `GridMap`, `Range`,
  `ProgressBar`, `RichTextLabel`, `InputEventAction`, `Shortcut`, `MeshLibrary`, plus existing
  Stage 1–5 node/UI/3D/animation/physics/navigation surfaces.
- SceneTree helpers and physics/3D camera/body APIs used by `dodge-the-creeps`,
  `kinematic-character-3d`, `pong`, `input-mapping`, `autoload`, and `serialization`.
- Asset loaders normalized for the P0 projects: `.mesh` (including compressed `RSCC` opaque
  meshes), `.ttf`/`.otf` metrics, `.ogg`/`.oga` audio containers, image/audio sidecar import
  options, and glTF sidecar options used by the corpus.

Verified targets: `macos-arm64` executable. Linux x86_64 remains unverified until issue 09 is
run. Other platform profiles remain metadata-only and never claim executable support.

## Known divergences, normalizations, and limitations

- **Renderer**: software 2D/3D subset; no full Forward+/Metal/pixel parity claim. Environment
  tone mapping mode 4 (AgX) is accepted and normalized rather than rejected; glow strength/bloom/
  levels/blend and directional shadow properties are validated and accepted where the corpus
  uses them, but full shadow/glow rendering fidelity is not claimed. `surface_material_override`
  is accepted for loading; lighting/shadow simulation fidelity remains limited to tested subset.
- **Physics engine and interpolation**: `Jolt Physics` project settings normalize to
  `GodotPhysics3D`; physics interpolation is disabled/normalized (`reset_physics_interpolation`
  is a deterministic no-op). Physics is the deterministic fixed-step subset, not a full engine
  port.
- **Global script classes**: if `.godot/global_script_class_cache.cfg` is absent, project `.gd`
  sources are scanned for `class_name`/`extends` as a deterministic compatibility fallback;
  when the cache exists it remains authoritative. Forward global-class references are compiled
  with deferred retries. This differs from Godot's cache-only behavior and is a documented
  normalization.
- **Fonts**: `.ttf`/`.otf` loading is metrics-only using TrueType `cmap`/`hmtx` tables with
  deterministic synthetic ASCII glyphs; no rasterization or full shaping/OT layout parity.
  BMFont text import remains the full captured-font path.
- **Opaque binary assets**: compressed `.mesh` (`RSRC`/`RSCC`) files load as opaque placeholder
  `ArrayMesh` resources (no surface extraction); `.ogg`/`.oga` files validate the `OggS`
  container and load as deterministic silent `AudioStreamWAV` placeholders (no Vorbis decoding).
- **Import option normalization**: image `compress/mode` (0..2) and `mipmaps/generate`,
  audio `compress/mode` (0..2), `edit/trim`, `edit/normalize`, and Godot 4.7 glTF sidecar
  options (`nodes/root_script`, `nodes/apply_root_scale`, `meshes/*`, `animation/import`,
  `gltf/naming_version`, `gltf/texture_map_mode`, import-script/material options) are accepted
  as deterministic no-ops where the corpus requires them; out-of-range values remain explicit
  `import.option_unsupported` diagnostics.
- **New P0 node/resource behavior**: `Marker2D` gizmo extents, `VisibleOnScreenNotifier2D`
  rect/show-rect placeholders (`is_on_screen` deterministic false), `GridMap` property/cell
  queries (empty cells/`-1`), `Range`/`ProgressBar`/`RichTextLabel` property and method subsets
  (plain text storage; BBCode is not parsed), `InputEventAction` properties, `Shortcut.events`
  storage, and `MeshLibrary` empty resource behavior are implemented for scene/load/script
  support; full interactive behavior is outside P0 scope.
- **Particle validation fix**: inverted Curve/Gradient validity predicates in
  `scene/particles.blood` were corrected (a bug fix, not a compatibility relaxation).
- **Out of scope / post-1.0**: broad UI widgets/containers (`HSplitContainer`/
  `VSplitContainer`, `TabContainer`, `Tree`, `TreeItem`, `CheckBox`, `CodeEdit`,
  `CodeHighlighter`, `GraphEdit`, `GraphNode`, `FoldableContainer`, `LinkButton`,
  `TextureProgressBar`, `SpinBox`, `OptionButton`, `MenuButton`, `ItemList`, `TextEdit`, and
  neighbors), `DisplayServer`/`Time`/`RenderingServer`/full `OS` host surface, `ENet`/real
  socket/HTTP/WebSocket transport and live multiplayer lifecycle, editor UI, C#/.NET,
  native GDExtension ABI execution, full renderer/audio/font fidelity, and full physics/engine
  parity.

## Post-1.0 inventory (ranked, grouped)

1. **UI widgets and containers** (P1 corpus blockers and remaining control-gallery/os-test
   surface): `HSplitContainer`/`VSplitContainer`, `TabContainer`, `Tree`/`TreeItem`,
   `FoldableContainer`, `CheckBox`/`CheckButton`, `OptionButton`, `MenuButton`, `SpinBox`,
   `HSlider`, `ItemList`, `TextEdit`/`CodeEdit`, `CodeHighlighter`, `GraphEdit`/`GraphNode`,
   `TextureProgressBar`, `LinkButton`, plus their theme/input/layout members.
2. **Host OS/display/time surface** (`os-test` first blockers): `Time` class, `Image.create`
   static API, `DisplayServer` global menu/window operations, `RenderingServer`, `Engine`,
   `OS` shell actions and feature queries beyond the safe subset.
3. **Real networking and multiplayer lifecycle** (`multiplayer-pong` first blockers):
   `ENetMultiplayerPeer`, `ENetConnection`, live peer/socket transport, and multiplayer
   lifecycle signals (`connected_to_server`, `peer_connected`, etc.).
4. **Full asset and rendering fidelity**: Vorbis/Ogg decode, mesh surface extraction, TrueType
   rasterization/shaping, full Forward+/glow/shadow/tonemap rendering, and expanded audio/video
   codecs.

Exact P1 first blockers are recorded in the table above; `corpus/report.json` is the source
of truth for current corpus classification.

## Issue status

| Rank | Issue | Priority | Status | Result |
| ---: | --- | --- | --- | --- |
| 1 | 01 Project settings and InputMap | P0 | resolved | project settings/InputMap no longer block startup |
| 2 | 02 `.tscn` `unique_id` | P0 | resolved | accepted/preserved; corpus advances |
| 3 | 03 GDScript typed loops and corpus syntax | P0 | resolved | typed loops/static inference; no P0 syntax blockers |
| 4 | 04 FileAccess/JSON/ConfigFile host I/O | P0 | resolved | sandboxed host I/O implemented; corpus advances |
| 5 | 05 ResourceLoader/ProjectSettings/safe OS | P0 | resolved | globals implemented; corpus advances |
| 6 | 06 InputMap and InputEvent runtime APIs | P0 | resolved | input-mapping strict pass |
| 7 | 07 P0 2D/3D node, UI, and SceneTree primitives | P0 | resolved | corpus P0 primitives and tests pass |
| 8 | 08 P0 corpus release gate, provenance, and docs | P0 | resolved | gate, report freshness, provenance, tests, and docs complete |
| 9 | 09 Linux x86_64 tier-one execution | P0 | ready-for-human | unverified target; requires executed Linux gate |
| 10 | 10 P1 clean unsupported classification | P1 | needs-triage | P1 exit-3 classification enforced and verified; post-1.0 inventory above |
| 11 | 11 Post-1.0 UI and host OS surface | Post-1.0 | needs-triage | inventory above |
| 12 | 12 Post-1.0 real network transports | Post-1.0 | needs-triage | inventory above |
