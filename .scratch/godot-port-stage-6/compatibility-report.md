# Stage 6 Compatibility Corpus Baseline

Baseline executed on 2026-12-30 against the merged Stage 5 tip (`9b4db65`, Blood `0.0.23`) on macOS arm64 with `/tmp/bloodot-stage6` built from that source.

## Corpus

Nine official Godot demo projects from `godotengine/godot-demo-projects` at commit `64e8cd6dd1495acf1dfa1461d632b9b18abeab0e` (MIT, `corpus/LICENSE.md`; screenshots/VCS/editor caches excluded; see `corpus/manifest.json`):

- P0 must-pass: `pong`, `dodge-the-creeps`, `kinematic-character-3d`, `input-mapping`, `autoload`, `serialization`
- P1 clean-classification: `control-gallery`, `os-test`, `multiplayer-pong`

Reproduce:

```sh
export PATH="$HOME/.blood/bin:$PATH"
blood build bloodot.runtime.main -o /tmp/bloodot-stage6
.scratch/godot-port-stage-6/run-corpus.sh --bloodot /tmp/bloodot-stage6 --out /tmp/stage6-corpus-report.json
.scratch/godot-port-stage-6/surface-gaps.sh --bloodot /tmp/bloodot-stage6 --out /tmp/stage6-surface-gaps.json
```

`run-corpus.sh` runs two layers:

- **Strict**: untouched project, `project validate` and `run --headless --quit-after 5 --fixed-fps 60 --seed 0`.
- **Probe**: temp copy with only `project.setting_unsupported` keys repeatedly stripped, to expose the next blocker. Probe results are diagnostic only; the mutilated copy is not a compatibility claim.

 All nine corpus trees remained byte-identical after the baseline run (`immutable: true`).

Post-ticket-01 strict rerun (2026-12-30): all nine projects advance past project settings and
InputMap parsing. The next blockers are `.tscn` `unique_id` (all projects, plus `MeshLibrary` in
`kinematic-character-3d` validate), GDScript typed `for` loops (`input-mapping` run), and
`ResourceLoader` (`autoload` run).

Post-ticket-02 strict rerun (2026-12-30): `.tscn` `unique_id` no longer blocks any project.
`input-mapping` validate reaches root `layout_mode` (run: typed `for` parse error);
`autoload` validate reaches root `anchors_preset` (run: `ResourceLoader`);
`control-gallery` validate reaches root `layout_mode` (run: `CodeHighlighter` subresource);
`os-test` validate reaches root `anchors_preset` (run: `RichTextLabel` type);
`pong`/`dodge-the-creeps`/`serialization`/`kinematic-character-3d`/`multiplayer-pong` validate
reach their next class/property/resource layers.

Post-ticket-03 strict rerun (2026-12-30): typed `for` loop variables parse, analyze, compile, and
execute (including `for action: StringName in keymaps.keys()`); `Vector2.LEFT`-style built-in
static constants infer their type. No P0 corpus parser/compiler syntax failure remains.
 `input-mapping` run reaches `FileAccess` (line 20) instead of the line-32 parse error; `pong`
 compiles and reaches `ColorRect` scene support. Remaining blockers: `FileAccess` (ticket 04),
 `ResourceLoader` (ticket 05), scene/resource classes (ticket 07), and `class_name` globals
 requiring `.godot/global_script_class_cache.cfg` (`serialization`, documented cache-only policy).

Post-ticket-04 strict rerun (2026-12-30): `FileAccess`, `JSON`, and script-facing `ConfigFile` load/save/value
methods are implemented with sandboxed host I/O, canonical ConfigFile/JSON codecs, and bounded
InputEvent object variant encoding; `stage6-host-io` matches the pinned oracle trace. Corpus
`input-mapping` and `serialization` no longer hit `FileAccess`/`JSON`/`ConfigFile` unsupported
class/member failures; next blockers are scene/settings (`layout_mode`, `ProgressBar`) and
GDScript/global-class issues (typed inference, `Player` global class cache) tracked by tickets
01–03 and 06–07.

Post-ticket-05 strict rerun (2026-12-30, merged with ticket 04): `ResourceLoader`, `ProjectSettings`,
and `OS` script singletons compile and run with sandboxed `load`/`exists`, Godot-compatible
settings defaults, trace-safe `globalize_path` tokens, read-only OS queries, and gated
`OS.shell_open` (`os.action_unsupported`). `autoload` run reaches
`scene.property_unsupported` `anchors_preset` (line 6); `serialization` run reaches
`script.analyze_error` missing `Player` global class cache (line 10); `input-mapping` reaches
`project.document_unsupported` `layout_mode` (validate, line 6) and typed-inference
`script.analyze_error` `current_key` (run, line 49). All nine corpus trees remained
byte-identical (`immutable: true`). Remaining P0 blockers are ticket 06 input runtime APIs,
ticket 07 node/UI/SceneTree primitives, and the documented cache-only class_name policy.

Post-ticket-06 strict rerun (2026-12-30): `InputMap.get_actions/has_action/action_get_events/
action_erase_events/action_add_event`, `InputEvent.as_text`, joypad event classes/fields, and
the bounded object-bearing Variant codec (including `StringName` dictionary keys) are implemented.
`input-mapping` strict `validate` and `run` now pass (exit 0): `InputRemapMenu.tscn` Control
layout hints (`layout_mode`, `anchors_preset`) are accepted, and overrides on instanced nodes
are applied as runtime properties so `ActionRemapButton` receives its `action` value. `pong`,
`dodge-the-creeps`, `kinematic-character-3d`, `serialization`, and `multiplayer-pong` no longer
report `project.input_event_unsupported` for joypad event classes; their strict blockers are
scene/resource classes (`ColorRect`, `SpriteFrames`, `MeshLibrary`, `ProgressBar`) and the
documented `class_name` cache policy. All nine corpus trees remained byte-identical
(`immutable: true`). Remaining P0 blockers are ticket 07 primitives and the documented
cache-only class_name policy.

## Strict and probe results

| Project | Tier | Strict failure (validate/run) | Settings probe (removed → next blocker) |
| --- | --- | --- | --- |
| `pong` | P0 | exit 3 `project.setting_unsupported` `display/window/stretch/scale_mode` | 3 settings → validate/run exit 3 `project.input_event_unsupported`: `InputEventJoypadButton` |
| `dodge-the-creeps` | P0 | exit 3 `project.setting_unsupported` `rendering/renderer/rendering_method` | 2 settings → `project.input_event_unsupported`: `InputEventJoypadButton` |
| `kinematic-character-3d` | P0 | exit 3 `project.setting_unsupported` `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` | 4 settings → `project.setting_unsupported`: `physics/3d/physics_engine 'Jolt Physics'` |
| `input-mapping` | P0 | exit 3 `project.setting_unsupported` `rendering/renderer/rendering_method` | 2 settings → validate `project.document_unsupported`: `unique_id` (line 5); run exit 1 `script.parse_error`: `Expected 'in' after loop variable.` (line 32, `KeyPersistence.gd` typed `for` loop) |
| `autoload` | P0 | exit 3 `project.setting_unsupported` `display/window/vsync/vsync_mode` | 3 settings → validate `project.document_unsupported`: `unique_id` (line 5); run `script.native_class_unsupported`: `ResourceLoader` (line 24) |
| `serialization` | P0 | exit 3 `project.setting_unsupported` `rendering/renderer/rendering_method` | 2 settings → `project.input_event_unsupported`: `InputEventJoypadMotion` |
| `control-gallery` | P1 | exit 3 `project.setting_unsupported` `display/window/vsync/vsync_mode` | 3 settings → `project.document_unsupported`/`scene.unsupported`: `unique_id` (line 37) |
| `os-test` | P1 | exit 3 `project.setting_unsupported` `rendering/renderer/rendering_method` | 2 settings → `project.document_unsupported`/`scene.unsupported`: `unique_id` (line 8) |
| `multiplayer-pong` | P1 | exit 3 `project.setting_unsupported` `display/window/stretch/scale_mode` | 3 settings → `project.input_event_unsupported`: `InputEventJoypadButton` |

## Unsupported surface referenced by the corpus

`surface-gaps.sh` reported 47 unsupported ClassDB classes and 46 unsupported member-token names referenced by copied scripts/scenes/project files (member tokens are a heuristic, not type-resolved; `bloodot capabilities` currently lists 223 supported classes, 778 unclaimed classes, and 4,366 unsupported direct-member entries).

### Unsupported classes (top 20 by project reach)

| Class | Projects | Occurrences | Notes |
| --- | ---: | ---: | --- |
| `InputEventJoypadButton` | 5 | 21 | project InputMap definitions in P0/P1 projects |
| `InputEventJoypadMotion` | 5 | 18 | project InputMap definitions |
| `ColorRect` | 4 | 4 | `pong`, `dodge-the-creeps`, `control-gallery`, `multiplayer-pong` |
| `OS` | 3 | 73 | `os-test`, `serialization`, `multiplayer-pong` |
| `RichTextLabel` | 3 | 10 | UI/control gallery and others |
| `ProjectSettings` | 3 | 5 | `serialization`, `os-test`, `multiplayer-pong` |
| `FileAccess` | 2 | 11 | `serialization`, `input-mapping` |
| `ProgressBar` | 2 | 4 | `serialization`, `control-gallery` |
| `LinkButton` | 2 | 3 | `control-gallery`, `multiplayer-pong` |
| `ResourceLoader` | 2 | 2 | `autoload`, `os-test` |
| `AnimatedSprite2D` | 1 | 11 | `dodge-the-creeps` |
| `Time` | 1 | 8 | `os-test` |
| `RenderingServer` | 1 | 5 | `os-test` |
| `CheckBox` | 1 | 4 | `control-gallery` |
| `TreeItem` | 1 | 4 | `control-gallery` |
| `ENetMultiplayerPeer` | 1 | 3 | `multiplayer-pong` |
| `JSON` | 1 | 3 | `serialization` |
| `ENetConnection` | 1 | 2 | `multiplayer-pong` |
| `Engine` | 1 | 2 | `os-test` |
| `FoldableContainer` | 1 | 2 | `control-gallery` |

Remaining classes: `SpriteFrames`, `HSeparator`, `HSplitContainer`, `Tree`, `ButtonGroup`, `CheckButton`, `CodeEdit`, `CodeHighlighter`, `ColorPickerButton`, `FoldableGroup`, `GraphEdit`, `GraphFrame`, `GraphNode`, `GridMap`, `HSlider`, `InputEventAction`, `ItemList`, `Marker2D`, `MenuButton`, `OptionButton`, `Shortcut`, `SpinBox`, `TabContainer`, `TextEdit`, `TextureProgressBar`, `VSplitContainer`, `VisibleOnScreenNotifier2D`.

### Unsupported member tokens (top 20)

| Member | Projects | Occurrences | Classes / notes |
| --- | ---: | ---: | --- |
| `get_viewport_rect` | 3 | 4 | `CanvasItem`; P0 `pong`/`dodge-the-creeps` |
| `call_group` | 2 | 3 | `SceneTree`; P0 `dodge-the-creeps`/`serialization` |
| `create_timer` | 2 | 3 | `SceneTree`; P0 `dodge-the-creeps` |
| `global_menu_remove_item` | 1 | 8 | `DisplayServer`; P1 `os-test` |
| `global_menu_add_item` | 1 | 4 | `DisplayServer`; P1 `os-test` |
| `set_value` | 1 | 4 | `ConfigFile`; P0 `serialization` |
| `action_get_events` | 1 | 3 | `InputMap`; P0 `input-mapping` |
| `action_add_event` | 1 | 2 | `InputMap`; P0 `input-mapping` |
| `action_erase_events` | 1 | 2 | `InputMap`; P0 `input-mapping` |
| `as_text` | 1 | 2 | `InputEvent`; P0 `input-mapping` |
| `get_window` | 1 | 2 | `Node`; P1 `multiplayer-pong` |
| `get_actions` | 1 | 1 | `InputMap`; P0 `input-mapping` |
| `look_at_from_position` | 1 | 1 | `Node3D`; P0 `kinematic-character-3d` |
| `quit` | 1 | 1 | `SceneTree`; P0 `kinematic-character-3d` |
| `reload_current_scene` | 1 | 1 | `SceneTree`; P0 `serialization` |
| `reset_physics_interpolation` | 1 | 1 | `Node`; P0 `kinematic-character-3d` |
| `save` | 1 | 1 | `ConfigFile`; P0 `serialization` |
| `connected_to_server` | 1 | 1 | `MultiplayerAPI`; P1 `multiplayer-pong` |
| `peer_connected` | 1 | 1 | Multiplayer lifecycle signal; P1 `multiplayer-pong` |
| `set_deferred` | 1 | 1 | `Node`; P0 `dodge-the-creeps` |

Full results (including `DisplayServer`/`Time`/`OS` host APIs, `ENet`/multiplayer lifecycle signals, and UI widget members) are produced by `surface-gaps.sh`.

## Ranked issues

| Rank | Issue | Priority | Status | Primary corpus/gate impact |
| ---: | --- | --- | --- | --- |
| 1 | [01 Standard project settings and InputMap](issues/01-project-settings-and-inputmap-compatibility.md) | P0 | resolved | Project settings/InputMap no longer block startup of any corpus project |
| 2 | [02 `.tscn` `unique_id` attribute](issues/02-scene-unique-id-attribute-compatibility.md) | P0 | resolved | `.tscn` `unique_id` accepted, preserved, and oracle-verified; corpus advances to next layers |
| 3 | [03 GDScript typed loop variables and corpus syntax](issues/03-gdscript-typed-loop-and-corpus-syntax.md) | P0 | resolved | Typed loop variables and built-in static constant inference parse/analyze/compile/execute; oracle-verified; no remaining P0 parser/compiler failures |
| 4 | [04 FileAccess, JSON, and ConfigFile host I/O](issues/04-script-host-io-fileaccess-json-configfile.md) | P0 | resolved | `FileAccess`/`JSON`/script `ConfigFile` surface implemented and oracle-verified; corpus advances past host I/O blockers |
| 5 | [05 ResourceLoader, ProjectSettings, and safe OS subset](issues/05-script-core-globals-resourceloader-projectsettings-os.md) | P0 | resolved | ResourceLoader/ProjectSettings/OS singletons implemented and oracle-verified; `autoload` advances to scene properties and `serialization` to global class cache |
| 6 | [06 InputMap and InputEvent runtime APIs](issues/06-inputmap-and-input-event-runtime-apis.md) | P0 | resolved | InputMap/InputEvent APIs and keymap persistence implemented; `input-mapping` strict validate/run exit 0 |
| 7 | [07 P0 2D/3D node, UI, and SceneTree primitives](issues/07-p0-2d-ui-and-scenetree-runtime-primitives.md) | P0 | ready-for-agent | Blocks `pong`, `dodge-the-creeps`, `autoload`, `serialization`, `kinematic-character-3d` |
| 8 | [08 P0 corpus release gate, provenance, and docs](issues/08-p0-corpus-release-gate-and-docs.md) | P0 | ready-for-agent | Release gate and support-matrix closure |
| 9 | [09 Linux x86_64 tier-one execution](issues/09-linux-x64-tier-one-execution.md) | P0 | ready-for-human | Unverified release target; requires executed Linux gate |
| 10 | [10 P1 clean unsupported classification](issues/10-p1-clean-unsupported-classification.md) | P1 | needs-triage | `control-gallery`, `os-test`, `multiplayer-pong` clean boundaries + post-1.0 inventory |
| 11 | [11 Post-1.0 UI widget and host OS surface](issues/11-post-1.0-ui-and-host-os-surface.md) | Post-1.0 | needs-triage | Broad UI/OS/DisplayServer gap inventory |
| 12 | [12 Post-1.0 real network transports](issues/12-post-1.0-real-network-transports.md) | Post-1.0 | needs-triage | ENet/WebSocket/live multiplayer gap inventory |

## Conclusions

1. **Project loading is the first wall, not gameplay.** All 9 demos fail before their main scene executes because of benign standard project settings; after scanning settings, InputMap joypad event types, `.tscn` `unique_id`, GDScript typed loop syntax, and script host classes are the next walls.
2. **P0 scope is bounded and concrete.** Six projects can become release-gate proof by fixing project/InputMap parsing, `unique_id`, typed loops, host I/O/globals, and a small set of 2D/UI/SceneTree APIs; broad UI widgets, OS/DisplayServer APIs, and real ENet networking belong to P1/post-1.0.
3. **Linux x86_64 is still an unexecuted release gate.** Nothing in the current baseline changes that; issue 09 must run on Linux before claiming release readiness.
