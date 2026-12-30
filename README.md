# Bloodot

A Godot runtime in Blood. It loads a Godot project's settings and main composed text scene,
instantiates nested/instanced `PackedScene` trees with subresources, overrides, owners, groups,
unique names, and stored connections, starts a `SceneTree` with Godot-ordered enter/ready/exit/
free lifecycles, process modes, pause state, priorities, and idle/physics frame phases, advances
deterministic frames from an injected fixed clock, runs Godot-compatible `Timer` nodes,
`Node2D`/`CanvasItem` composition and draw order, `Camera2D` framing and selection,
`CanvasLayer` layer ordering/transforms/viewport following, `Viewport`/`SubViewport` offscreen
render targets with independent 2D/3D child scenes/cameras, update modes, transparent backgrounds,
nested composition, and `ViewportTexture` display, `Sprite2D` textured quad rendering
with inherited texture filter/repeat, clipping, and pixel snapping, root stretch
framing/letterboxing for disabled/`canvas_items`/`viewport` modes and aspect policies,
WAV/FLAC audio import and deterministic fixed-frame `AudioStreamPlayer` playback with
`AudioBusLayout`/`AudioServer` named-bus mixing, deterministic `Animation`/`AnimationLibrary`/
`AnimationPlayer` value, transform, and method-track playback with interpolation, loop/ping-pong,
seeking, pause, reverse, speed scaling, signals, and deferred callbacks, deterministic
`AnimationTree` blend-tree/state-machine parameter evaluation with blended value/3D tracks,
method-track callbacks, transitions, and playback signals, and asynchronous
windowed audio delivery
through a host sink, keyboard/mouse/focus input queued before frame callbacks with project
`InputMap` actions, pointer coordinate mapping, deterministic scenario input injection, and
`Input` pressed/just-state/strength/vector/velocity queries; it emits a versioned
newline-delimited JSON trace.

Stage 3 adds a pure-Blood GDScript front end, analyzer, compiler, bytecode VM, built-in values
and utilities, script resources and attachment, read-only global class cache, autoloads,
coroutines and signals, and oracle-derived script conformance fixtures. Scripts load read-only
as `GDScript` resources, run deterministically with bounded budgets, emit normalized output,
diagnostic, and backtrace trace events, and keep unsupported syntax, native members, and
built-in requests explicit instead of silently falling back.

Godot value semantics are implemented over an explicit engine
store: UTF-32 `GodotString`, interned `StringName`, segment `NodePath`, a closed `Variant` sum,
typed `Array`/`Dictionary`, shared handle-backed `Packed*Array` storage, numeric conversions,
and a public `ConfigFile` text parsing and value access API. Project settings come from Godot
`project.godot` ConfigFile semantics; `res://` and `user://` paths resolve with Godot's rules, and
startup metadata is cached in an isolated content-addressed cache directory. Text `.tscn` and
`.tres` documents load through a transactional resource loader with header and sidecar UIDs,
path fallbacks, shared resource identity, and observable `RefCounted`/`WeakRef` lifetime.
Uncompressed Godot 4.9 binary `RSRC` `.res`/`.scn` resources load through the same transactional
loader with external dependencies, subresources, UIDs, properties, and scene templates. The
binary loader covers the supported presentation surface: `Sprite2D`, `Camera2D`, `CanvasLayer`,
`Viewport`/`SubViewport`, `ViewportTexture`, `Image`/`ImageTexture`/`CompressedTexture2D`,
`AudioStreamWAV`/`AudioStreamFLAC`/`AudioStreamPlayer`, `AudioBusLayout`, `Rect2`, and
`Transform2D`, with text-parity traces, captures, and audio sidecars.
Signals cover user declarations, connection flags, bound `Callable` arguments, emission order,
automatic disconnect on receiver free, and stored `.tscn` connections; Node lifecycle signals,
SceneTree frame signals, `free`/`queue_free`, deferred calls, and frame flush points follow
Godot's object lifetime and processing order. Frame captures render the root viewport to
canonical RGBA8 PNG sidecars from project stretch framing (mode/aspect/scale), resized root
window dimensions, clear color, and transparent background settings, compare through
exact-or-tolerance image policies, and enforce capture path safety without modifying project
files. Windowed `run` opens one main window through Blood's
`ui`/`gpu` desktop packages, honors project window settings and documented CLI overrides, uploads
and presents the canonical root-viewport frame, handles close/quit and resize events, and exposes
minimal `Window`/`DisplayServer` members through the same scenario reflection surface; headless
runs keep using no display server. Audio sources import through the shared content-addressed cache
with `.import` option handling, and canonical 32-bit stereo WAV captures compare against the
pinned Godot PNG+WAV movie profile with exact or declared tolerance policies.
Generated `ClassDB` descriptors cover the pinned engine classes, reflection exposes property
defaults/conversion, methods, and `Callable` dispatch for the supported surface, and
`bloodot capabilities` prints the machine-readable supported/unsupported surface report. The
primary test seam is declarative scenarios executed by both Bloodot and a GDScript oracle
driver, compared against checked-in goldens with recorded provenance.

## Pinned baselines

- **Blood toolchain:** `0.0.23`, pinned in `workspace.blood`; reference checkout commit
  `015cec89e8eb3684cdd9a42a863fb1b3dbbdc6d9`.
- **Godot reference:** 4.9 development checkout commit
  `b729a56c899680fdc5093270d727c5c8f31479a9`.
- **Oracle binary:** macOS arm64 `template_debug` render-capable build of the pinned Godot
  source (`scons platform=macos target=template_debug arch=arm64 metal=yes vulkan=no opengl3=no disable_path_overrides=no`),
  version `4.9.dev.custom_build.b729a56c8`, renderer `Metal 4.0 - Forward+` (rendering driver
  `metal`, rendering method `forward_plus`), and recorded canonical artifact BLAKE3 digest
  `282864e86dcec6d9f780a86273855ddcfada706255419ba6477ad4dc0d2d551e`. A default/headless Godot
  build reports the same version string but uses the dummy renderer and cannot produce capture
  frames, so version alone does not identify the oracle: `--oracle` checks the pinned version
  first and runs the renderer capability probe only when capture cases are selected (structural
  oracle runs stay headless), and capture goldens/provenance record the renderer, build
  identity, and canonical digest as recorded provenance (the supplied oracle binary's digest is
  not required to match). Rebuild the pinned render-capable oracle from an existing Godot source
  checkout at the pinned commit with `conformance/oracle/build_oracle.sh [godot-source-dir]`
  (see "Conformance harness and goldens"). Capture oracle regeneration and verification require
  macOS arm64 with a display-capable Metal session; the tier-one Linux x64 gate is offline and
  uses the checked-in oracle-derived goldens and sidecars without launching Godot.
- **License and provenance:** MIT project license in `LICENSE`, Godot Engine MIT attribution
  in `THIRD_PARTY_NOTICES.md`, and the checked-in origin/digest manifest
  `metadata/provenance_manifest.json`.

## Build and run

```sh
blood check
blood test
blood lint
blood build bloodot.runtime.main -o ./bloodot
./bloodot run --headless --path fixtures/hello
./bloodot scenario --headless --path fixtures/hello \
  --scenario conformance/scenarios/walking-skeleton.json
./bloodot scenario --headless --path fixtures/script-language \
  --scenario conformance/scenarios/script-language-core.json
./bloodot scenario --headless --path fixtures/script-resources \
  --scenario conformance/scenarios/script-resources-preload-load.json
./bloodot capabilities
./bloodot run --headless --path fixtures/settings \
  --scene res://scenes/alt.tscn --cache-dir /tmp/bloodot-cache \
  --fixed-fps 30 --quit-after 4 --seed 42 --trace /tmp/trace.jsonl
./bloodot scenario --headless --path fixtures/timers \
  --scenario conformance/scenarios/timer-behavior.json --fixed-fps 60 --seed 0
./bloodot scenario --headless --path fixtures/root-viewport \
  --scenario conformance/scenarios/root-viewport-capture.json --capture-dir /tmp/captures
./bloodot scenario --headless --path fixtures/subviewport \
   --scenario conformance/scenarios/subviewport-render.json --capture-dir /tmp/subviewport-captures
./bloodot scenario --headless --path fixtures/stage4-viewport3d \
   --scenario conformance/scenarios/stage4-viewport3d-runtime.json --capture-dir /tmp/viewport3d-captures
./bloodot scenario --headless --path fixtures/audio \
  --scenario conformance/scenarios/audio-capture.json --capture-dir /tmp/audio-captures
./bloodot run --headless --path fixtures/movie \
  --fixed-fps 60 --quit-after 2 --write-movie /tmp/movie.png
```

`fixtures/hello` is the minimal walking-skeleton fixture: a `project.godot` selecting
`res://main.tscn` and a text scene with one `Node` named `Main`.

`fixtures/settings` is the project-settings/override fixture, with `scenes/main.tscn`,
`scenes/alt.tscn`, and a `notes.txt` under `res://`; `fixtures/settings-custom` covers
`config/custom_user_dir_name`.

`fixtures/resources` exercises text resource loading: header UIDs (`gradient.tres`,
`ext.tres`), a sidecar UID (`ext.tres.uid`), path fallback for an unknown UID, subresources and
external references (`bundle.tres`), relative external paths (`nested/relative.tres`), and a
scene root with resource metadata (`node_bundle.tscn`). `fixtures/composition` supplies nested
instanced scenes (`shared.tres`, `sub.tscn`, `main.tscn`) for composition overrides, owners,
groups, unique names, and connections. `fixtures/scene-tree` supplies a nested Node fixture with
stored lifecycle signal loggers for enter/ready/exit/reparent/queue-free probing.
`fixtures/timers` supplies a Timer fixture with autostart, one-shot, paused, physics-callback,
and manual timers plus stored `timeout` loggers. `fixtures/node2d` supplies nested `Node2D` and
`Node` nodes with transform, skew, visibility, modulate, z-order, top-level, and stored
`visibility_changed`/`hidden` loggers. `fixtures/sprite2d` and `fixtures/sprite2d-transformed`
supply embedded `ImageTexture` resources and `Sprite2D` scene nodes for textured capture and
reflection conformance. `fixtures/subviewport` supplies nested and sibling `SubViewport`
targets, `ViewportTexture` subresources, transparent and update-mode targets, and root/camera
displays for offscreen rendering, composition, capture, and invalidation conformance.
`fixtures/stage4-viewport3d` adds root 3D cameras/meshes, a 3D `SubViewport` with its own
`Camera3D`, mesh, and `Panel` UI overlay, nested `ViewportTexture` composition, and a scene
script that resizes/updates the target and binds `get_texture()`.
`fixtures/stage4-viewport3d-diagnostics` supplies malformed SubViewport sizes, update modes,
missing `ViewportTexture` paths, unsupported viewport properties, count/pixel budget violations,
and a 3D composition cycle.
`fixtures/audio` supplies stereo 44.1 kHz WAV sources and an
`AudioStreamPlayer` scene for oracle-compared streaming, loop, volume/pitch, pause, and capture
conformance; `fixtures/audio-buses` adds a project `audio/buses/default_bus_layout` layout and
named `Music`/`Effects` bus players for oracle-compared bus mixing, mute, solo, volume, fallback,
and unsupported-layout diagnostics; `fixtures/audio-flac` supplies a FLAC source with a `.import`
sidecar; and `fixtures/audio-bad` supplies malformed, unsupported-container/format,
limit-exceeded, and invalid sidecar diagnostics. `fixtures/movie` combines a rendered `Sprite2D`
with an autoplaying embedded `AudioStreamWAV` resource for PNG+WAV movie capture and CLI
`--write-movie` parity checks. `fixtures/stage4-animation` supplies an `AnimationLibrary` with
linear value, method, ping-pong, and autoplay `Animation` resources for playback and API
conformance; `fixtures/stage4-animation-invalid` supplies unsupported track/interpolation/update
and malformed key, library, and limit resources for stable diagnostics.
`fixtures/input` supplies a 64x64 `canvas_items`/`keep` project with `move_right`
(`D` physical + left mouse, deadzone `0.25`), `move_left` (`A` physical, deadzone `0.25`),
`sprint` (`A` keycode + Shift, deadzone `0.2`), and `fire` (right mouse) actions for
oracle-compared input conformance. Its scenarios are `input-transitions.json` (key/mouse
press/release and action transitions, just-state timing, modifier subset/exact matching,
`get_action_strength`/`get_action_raw_strength`, `get_vector`/`get_axis`, deadzone updates,
`action_press`/`action_release`, focus-loss release, queued-before-frame and event ordering
before process callbacks), `input-pointer-mapping.json` (initial mouse position, velocity
queries, motion relative mapping, resize margins, and `canvas_items` scaling through the root
window), and `input-diagnostics.json` (malformed/invalid `inject_input` payloads and
unsupported Input/InputMap members).
`fixtures/binary` supplies uncompressed binary `.res`/`.scn` equivalents for the same supported
resource and composed-scene surface, including binary external dependencies, UIDs, real-double
and big-endian payload variants, a binary main scene, and a rejection corpus.
`fixtures/binary-presentation` supplies text and binary presentation resources and scenes
(`Sprite2D`, `Camera2D`, `CanvasLayer`, `SubViewport`/`ViewportTexture`, image/texture
resources, WAV/FLAC audio, `AudioBusLayout`, `Rect2`/`Transform2D`, external image imports, and
UID-resolved references), binary main-scene capture/audio parity, and malformed/unsupported
presentation diagnostics with transactional rollback.
`fixtures/script-*` and `fixtures/global-classes` supply standalone and project-integrated
GDScript fixtures covering lexer/parser syntax, analyzer/compatibility diagnostics, functions
and classes, built-ins and typed containers, callables/lambdas/signals, await/coroutine
cancellation and backtraces, script resources (`preload`/`load`, UID/relative resolution,
binary rejection, reflection), attachment/replacement, `@onready`/`%UniqueName`, lifecycle/
process/input callbacks, script-created nodes, presentation/audio changes, warnings, limits,
and complete/missing/malformed/stale global class cache behavior. Their registered scenarios are
`script-language-*`, `script-functions-*`, `script-classes-*`, `script-builtins-*`,
`script-callables-*`, `script-await-*`, `script-resources-*`, `script-attachment`,
`script-lifecycle-*`, `script-native-*`, `script-input-*`, `script-created-nodes`,
`script-warnings-*`, `script-runtime-backtrace`, `global-classes-*`, and `autoload-*`.

`blood test` is offline: it runs the checked-in golden comparison without a Godot binary or
network access. For capture goldens it decodes checked-in sidecars and generated sidecars and
compares dimensions, per-channel deltas, mismatch ratio, and dirty bounds under each capture's
exact-or-tolerance policy.

## Tier-one verification

Tier-one targets are macOS arm64 (`macos-arm64`) and Linux x64 (`linux-x64`) using the pinned
Blood `0.0.23` toolchain from `workspace.blood`. The release gate on either target is:

```sh
export PATH="$HOME/.blood/bin:$PATH"
./scripts/tier-one.sh
```

The script rejects platforms other than `Darwin arm64` and `Linux x86_64`, then runs:
`blood check`; `blood lint` (must exit 0 with zero findings);
`BLOOD_NO_VERDICT_CACHE=1 blood test`; `blood build --release bloodot.runtime.main` and
`blood build --release bloodot.conformance.main` into a temporary directory; generated
ClassDB/extension-API/surface/provenance freshness comparisons; pure-package capability and
FFI boundary checks; offline release conformance via `--verify-release`; byte-identical repeated
scripted capture, audio capture, and script diagnostic runs; four concurrent scripted runs
sharing one cache; deterministic repair of a corrupted cache entry; isolated cache comparison;
a scripted warnings-as-errors exit status probe; and a fixture/conformance tree immutability
check. It requires no Godot binary, display server, audio device, or network access.
The script was executed on macOS arm64 with Blood `0.0.23`; Linux x64 runs the same offline
script with Blood `0.0.23` and Clang 16 or newer (the Linux toolchain is not bundled in the
macOS development environment, so the Linux invocation is documented rather than claimed as
observed here). Release binaries link only the platform C runtime (macOS `libSystem`, Linux
`libc`); no upstream Godot C++ is linked.

`blood test` is the offline conformance gate: it verifies every supported-surface manifest
class/member/builtin/format/flag has existing scenario or metadata evidence, every supported
member's name appears in at least one linked scenario step file, every checked-in golden is
registered in `conformance/cases.json` and carries the pinned Godot commit/version and matching
oracle version, recomputes scenario and fixture BLAKE3 hashes, compares Bloodot's trace
byte-for-byte with each golden, and requires every fixture to remain unchanged after a run.
The same assertions fail if an evidence file is missing or outside
`conformance/scenarios/`, `conformance/goldens/`, or `metadata/`, or if a golden lacks the
pinned upstream provenance.

### Optional real-display smoke check

The tier-one gate is headless and display-free; windowed and live-audio behavior is covered
without a display server by the `WindowHost.Memory` and `AudioSink.Memory` contract tests
(`runtime/windowed_tests.blood`, `runtime/audio_sink_tests.blood`). On a host with a working
display server, the live window and input polling path can be exercised manually (not part of
the gating CI run):

```sh
./bloodot run --path fixtures/movie --fixed-fps 60 --quit-after 2 --write-movie /tmp/bloodot-smoke.png
```

This creates and presents the main window with the canonical root-viewport frames, polls
close/quit and input events, and writes numbered PNGs plus `/tmp/bloodot-smoke.wav`. Pass
`--audio-driver dummy` when the host has no audio output device. A missing display fails
cleanly with `window.open_failed` (exit 1) rather than falling back to headless. The live UI
window host honors explicit window position through the public `ui.Window.set_panel_origin` API
(with the macOS bottom-left Y-axis flip) and rejects borderless, non-resizable, maximized, and
minimized windows with `window.setting_unsupported` (exit 3) because the pinned `ui` package has
no setter APIs for them; the memory host used by the contract tests supports all project window
settings.

`--verify-release` additionally runs every conformance scenario (including all scripted
fixtures and capture/audio cases) through the given release binary headlessly against the
original fixture with isolated cache, trace, and capture paths, compares its trace
byte-for-byte with the golden, requires exit status 0 with empty stdout/stderr, and requires
every fixture's file hashes to be unchanged. Capture scenarios pass `--capture-dir` and compare
generated PNG/WAV sidecars against golden sidecars using the recorded policy. It also probes
the documented failure exit statuses (missing project = 1, unknown option = 2, display option =
3) and checks that the checked-in provenance manifest is current. The tier-one script adds
repeated-run byte-identical trace/capture/audio/diagnostic checks, shared-cache concurrency,
cache corruption/rebuild, isolated caches, and a scripted warnings-as-errors exit 1 probe. No
upstream Godot C++ is linked into either binary; the Godot oracle is only launched by the
explicit oracle jobs below.

## Package boundaries

- `bloodot.core` — pure shared engine values and explicit engine state: failure classifications,
  UTF-32 `GodotString`, the interned `StringName` table, `NodePath`, math structs, the closed
  `Variant` sum, `ContainerType`, handle-backed `ValueStore` containers (`Array`, `Dictionary`,
  all `Packed*Array` types), `Callable` slots, generated `ClassDB`/extension-API descriptors,
  the pinned GDScript warning table, and conversions, equality, and ordering. Generated surface
  metadata and the embedded capability report stay pure and self-contained. No capabilities, no
  FFI.
- `bloodot.binding` — pure shared native property/method binding layer used by both scenario
  actions and the GDScript VM: supported-surface checks, Godot value conversion, property and
  method dispatch, lifecycle/process/input callbacks, and stable diagnostics. No capabilities,
  no FFI; depends on `bloodot.core`, `bloodot.formats`, `bloodot.scene`, and
  `bloodot.presentation`.
- `bloodot.presentation` — pure root-viewport rendering, canonical RGBA8 PNG encoding/decoding
  (via the pinned Blood `image` package), and frame diff reporting. No capabilities, no FFI.
- `bloodot.formats` — pure readers and codecs for `project.godot`, text `.tscn`/`.tres`
  documents, Godot text Variant syntax with `ExtResource`/`SubResource` references, UID
  canonicalization, `ConfigFile` (`parse`, `get_value`, `get_sections`, `has_section`,
  `has_section_key`, `get_section_keys`), and `ProjectSettings` parsing and lookup. No
  capabilities, no FFI.
- `bloodot.scene` — pure node model with ids, owners, groups, unique-name flags, scene file
  paths, stored connections, recursion/path lookup and mutation helpers, a minimal `SceneTree`,
  `Node` state, `Timer` processing helpers, `CanvasItem`/`Node2D` visibility and f32 transform
  math, `PackedScene` template validation/instantiation (nested instances, overrides, ownership,
  localized resources), and the supported `Resource`/`Gradient`/`PackedScene` classes,
  properties, defaults, reflection conversions, packed copy-on-get/copy-on-set boundaries, and
  shallow duplication. No capabilities, no FFI.
- `bloodot.scripting` — pure GDScript lexer, parser, analyzer, compiler, module serializer,
  deterministic bytecode VM, lambdas/callables/signals, coroutines, built-in values and
  utilities, global class cache parsing, warnings, diagnostics, and deterministic limits. Host
  filesystem, native dispatch, output, and diagnostics enter only through the narrow injected
  `ScriptHost` interface. No capabilities, no FFI; depends only on `bloodot.core`.
- `bloodot.runtime` — the `bloodot` executable, host filesystem and standard-stream access,
  command parsing, scenario execution, object-handle and `Callable` dispatch, reflection
  methods, script resource loading/attachment, transactional resource loading and UID
  resolution, VFS/user-data derivation, cache management, injected fixed-clock/seeded-random
  services, capability output, and trace output.
  Filesystem, environment, and standard-stream access are confined here; it has no process
  capability. Its `caps` are `.Fs`, `.Env`, and `.Stdio`; dependencies are `bloodot.core`,
  `bloodot.binding`, `bloodot.scripting`, `bloodot.formats`, `bloodot.presentation`,
  `bloodot.scene`, `ui`, and `audio`. It uses the
  `ui` package's host FFI (`blood_ui_*`) for the live window layer and the `audio_device.c`
  C shim (`bloodot_audio_*`) for live audio output.
- `bloodot.conformance` — test-only golden harness and the explicit oracle verification,
  regeneration, release verification, provenance, and metadata generation commands. Its `caps`
  include `.Process`; it depends on `bloodot.runtime`, `bloodot.formats`, and
  `bloodot.presentation`. Oracle-only driving code (`conformance/oracle/oracle_driver.gd`) and
  checked-in metadata generators live here, outside the runtime packages, and normal tests never
  start a child process.

## Command line

```text
bloodot run [--headless] --path <project> [--scene <path>] [--cache-dir <dir>] [--fixed-fps <n>] [--quit-after <frames>] [--seed <u64>] [--trace <file>]
  [--windowed|--fullscreen] [--resolution <W>x<H>] [--position <X>,<Y>]
  [--rendering-driver software] [--audio-driver dummy|system]
  [--write-movie <base>.png]
bloodot scenario --headless --path <project> --scenario <file> [--scene <path>] [--cache-dir <dir>] [--fixed-fps <n>] [--seed <u64>] [--trace <file>] [--capture-dir <dir>]
bloodot capabilities
```

- `--path <project>` or `--path=<project>` is required by `run` and `scenario` and names the
  directory containing `project.godot`.
- `--scenario <file>` or `--scenario=<file>` is required by the `scenario` command and rejected
  by `run`.
- `--scene <path>` or `--scene=<path>` overrides the effective main scene accepted by
  `application/run/main_scene`. It accepts `res://...` or a project-relative path, is normalized
  to `res://...`, and may be used when the project has no main scene setting. Other schemes fail
  with `cli.scene_unsupported`; malformed, absolute, backslash, empty, `.` or `..` segments fail
  with `cli.scene_invalid`.
- `--cache-dir <dir>` or `--cache-dir=<dir>` selects the isolated Bloodot cache directory. It
  must not equal the project directory or resolve inside it (`cache.dir_invalid`); lexical paths
  and symlink-resolved targets/parents are checked so a link cannot redirect cache writes into
  the project. Without it, the cache defaults to `<OS cache root>/bloodot`; an unavailable OS
  cache directory reports `cache.dir_unavailable` instead of writing into the project.
- `--headless` keeps the run display-free: no window is opened, presented, or closed. Without
  `--headless`, `run` opens one main window through the live `WindowHost` layer (`ui.Window` and
  `ui.Scene`), uploads each canonical root-viewport RGBA8 frame as an image, presents it, applies
  host close/quit and resize events (resize updates the root viewport and later capture
  dimensions), and closes cleanly; the trace starts with `"mode":"windowed"` instead of
  `"mode":"headless"`. `scenario` still requires `--headless` and rejects display options with
  `cli.display_unsupported`.
- Window overrides are parsed and validated before reading the project: `--windowed`,
  and `--fullscreen` select the window mode; `--resolution <W>x<H>`
  or `--resolution=<W>x<H>` overrides the window size (positive dimensions, max `16384` per axis
  and `32,000,000` pixels); `--position <X>,<Y>` or `--position=<X>,<Y>` overrides the window
  position (signed 32-bit integers); `--rendering-driver software` and
  `--audio-driver dummy|system` are accepted. Project window settings continue to support
  borderless, resizable, always-on-top, and maximized/minimized modes. `--audio-driver`
  defaults to `system`: windowed `run` opens the host `AudioSink.Live` adapter, opens it at the
  project mix rate with stereo output, and submits each fixed frame's mixed block asynchronously
  after advancing the frame; dropped, late, or unavailable device blocks never feed back into
  engine state, playback/finished timing, captures, or the trace. `--audio-driver dummy` and all
  headless runs bypass device delivery through the dummy sink (blocks are accepted and
  discarded). Invalid resolution/position values fail with `cli.invalid_value` (exit 2).
- Other display, rendering, and window options (`--transparent`, `--disable-vsync`,
  `--single-window`, `--display-driver`, other `--rendering-driver`/`--rendering-method` values,
  other `--audio-driver` values, `--screen`, and `=value` forms of flag-only options) fail with
  `cli.display_unsupported` (exit 3) before reading the project or emitting a trace. The live UI
  window layer explicitly reports `window.setting_unsupported` (exit 3) for output-affecting
  settings the pinned `ui` package cannot express (borderless, non-resizable, maximized,
  minimized). Explicit position is honored by the live host via `ui.Window.set_panel_origin`
  (converting Godot top-left coordinates to the platform panel origin, flipping Y on macOS
  bottom-left displays) and by the deterministic memory host used by headless contract tests;
  exclusive fullscreen (project mode `4`) is rejected during project parsing.
- `--fixed-fps <n>` or `--fixed-fps=<n>` injects the fixed frame rate used by scenario frame
  deltas (`1 / fixed_fps` seconds); default `60`. The value must be a positive decimal integer;
  zero, non-decimal, negative, or out-of-range values report `cli.invalid_value` (exit 2).
- `--write-movie <base>.png` or `--write-movie=<base>.png` records a `run` as a Godot PNG+WAV
  movie from the root viewport: each executed frame writes a canonical RGBA8 PNG named
  `<base-without-.png><8-digit-frame>.png` (`00000000`, `00000001`, …) and the run writes a
  matching canonical 32-bit stereo PCM WAV named `<base-without-.png>.wav`. Each fixed frame
  mixes exactly `audio/driver/mix_rate / fixed_fps` sample frames (integer division), so the WAV
  sample budget and rate follow the project mix rate and effective fixed fps. Movie recording
  uses the fixed clock rather than wall time: `fixed_fps` defaults to `60` (also the movie
  default) and `--fixed-fps <n>` may override it in either option order; invalid fixed-fps
  values still fail `cli.invalid_value` (exit 2). Both headless and windowed runs record movies
  through the same canonical renderer and deterministic audio mixer as scenario captures, with
  deterministic file naming/order and byte-identical output across repeated runs. Only the
  `.png` extension is supported (case-insensitive); other containers such as `.avi` or `.ogv`
  fail with `cli.movie_unsupported` (exit 3). The base path must be a filesystem path outside
  the project; `res://`, `user://`, and paths equal to or inside the project fail with
  `cli.movie_invalid` (exit 2). Missing parent directories are created recursively; all frames
  and the WAV are staged in memory and published atomically with temporary sibling files and
  rename only after the run succeeds, rolling back already written files on failure
  (`capture.write_failed`, exit 1) so a failed recording leaves no partial movie or trace. The
  project tree remains byte-for-byte unchanged; movie and scenario capture output share capture
  path validation and atomic batch writing. `--write-movie` is accepted by `run` only.
- `--quit-after <frames>` or `--quit-after=<frames>` sets how many frames `run` advances before
  quitting; default `1`, positive decimal integer, `run` only (the `scenario` command rejects it
  as `cli.unknown_option`). The trace ends with `run_finished` carrying the advanced frame count.
- `--seed <u64>` or `--seed=<u64>` seeds the injected deterministic SplitMix64 random stream;
  default `0`, unsigned 64-bit decimal integer. No wall-clock or OS entropy is read.
- `--trace <file>` or `--trace=<file>` writes the completed trace atomically to `<file>` and
  leaves standard output empty. The path must be a filesystem path outside the project; `res://`
  and `user://` paths and paths equal to or inside the project report `cli.trace_invalid`
  (exit 2), including symlink targets or parents that resolve into the project, and write failures
  report `io.write_failed` (exit 1). The trace file is only written after the run succeeds, so
  failed runs leave no partial trace.
- `--capture-dir <dir>` or `--capture-dir=<dir>` is accepted by `scenario` and names a
  filesystem directory outside the project (`cli.capture_invalid`, exit 2) where each
  `capture_frame` step writes its sidecar as `<name>.png` and each `capture_audio` step writes
  its cumulative canonical WAV sidecar as `<name>.wav`. Without it, capture steps still emit
  their trace events but write no sidecars. Sidecars are staged in memory, written atomically
  after all steps succeed, and rolled back on write failure (`capture.write_failed`, exit 1);
  invalid names, duplicate names, unsupported targets, and unsafe paths fail with
  `capture.name_invalid`/`capture.name_duplicate`/`capture.target_unsupported`/
  `capture.path_invalid` without leaving a trace.
- `-h` / `--help` prints usage and exits 0.
- `capabilities` prints the self-contained machine-readable supported-surface JSON report
  (supported classes/members, built-ins with verified methods, utilities, global enums and
  constants, diagnostics, formats, and flags with evidence; unsupported classes, direct members,
  built-ins, utilities, enums, and constants; pinned commit/version; and ClassDB/extension-API
  source hashes and extension-API source digest) and requires no project flags.
- Unknown commands, unknown options, extra arguments, and missing option values are usage errors.

### Exit status

| Status | Meaning | Examples |
| --- | --- | --- |
| `0` | Success or help | Fixture run, scenario run (including nonfatal runtime script errors recorded as diagnostics/trace events), `capabilities`, `--help`, trace file write |
| `1` | Project or runtime failure | Missing project, scenario, or scene file; missing main scene; invalid project setting; malformed project, scene, resource, ConfigFile, or text Variant; missing resource dependency; resource dependency cycle; invalid resource property value; invalid VFS path; cache write/unavailable failure (`cache.*`, `import.cache_failed`); trace file write failure (`io.write_failed`); container type mismatch or index out of range; missing scenario target; invalid tree operation (`scenario.tree_invalid`); invalid `ViewportTexture` binding (`scene.reference_invalid`); freed capture target (`capture.target_invalid`); script load/parse/analyze/compile failure, missing script/preload, inheritance cycle, warning escalated to error, or script limit breach (`script.*`, `autoload.*`); I/O failure |
| `2` | Command-line or scenario configuration failure | Unknown option, missing `--path`/`--scenario`/option value, invalid numeric flag value (`cli.invalid_value`), invalid or empty `--scene`, `--trace` path inside the project or using `res://`/`user://` (`cli.trace_invalid`), cache or `--capture-dir` path inside the project (`cli.capture_invalid`), `capture.name_invalid`/`capture.name_duplicate`, `--write-movie` path inside the project or using `res://`/`user://` (`cli.movie_invalid`), unknown scenario action, malformed scenario JSON, missing variable, invalid argument |
| `3` | Unsupported feature request | Unsupported display/rendering/audio options, unsupported `config_version` or project feature tag, UID main scene, unsupported scene override scheme, unsupported VFS path scheme, unsupported `.tscn`/`.tres` format, compressed `RSCC` or unsupported binary format/flags/script/variant/type, unsupported resource class/type/extension or resource property, unsupported node class or scene node property, unsupported scenario schema version, unsupported property/method/class/conversion, unsupported presentation or window setting (`project.setting_unsupported`, `window.setting_unsupported`), exclusive fullscreen, unsupported capture target (`capture.target_unsupported`), cyclic `ViewportTexture` composition (`viewport.composition_cycle`), unsupported movie container/extension (`cli.movie_unsupported`), unsupported GDScript syntax/annotation/language feature, unsupported script base/native class/member/built-in/utility (`script.unsupported_feature`, `script.base_unsupported`, `script.native_class_unsupported`, `script.native_member_unsupported`, `script.builtin_unsupported`, `script.utility_unsupported`), and unsupported autoload/input-event resource type |

## Diagnostics

Diagnostics are written to stderr as `bloodot: <code>: <message>` with ` (line N)` when a source
line applies. Script diagnostics additionally appear in traces as normalized `script_diagnostic`
events with phase, severity, code, `res://` path, line, column, function, and message. Stable
runtime, CLI, capture, and resource codes:

- `cli.missing_command`, `cli.unknown_command`, `cli.unknown_option`, `cli.missing_value`,
  `cli.missing_path`, `cli.missing_scenario`, `cli.unexpected_argument`,
  `cli.invalid_value`, `cli.trace_invalid`, `cli.capture_invalid`, `cli.movie_invalid`,
  `cli.movie_unsupported`, `cli.display_unsupported`, `cli.scene_invalid`, `cli.scene_unsupported`
- `project.settings_missing`, `project.malformed`, `project.config_unsupported`,
  `project.feature_unsupported`, `project.main_scene_missing`, `project.setting_invalid`,
  `project.setting_unsupported`, `project.input_event_unsupported`
- `window.open_failed`, `window.present_failed`, `window.render_failed`,
  `window.setting_unsupported`, `window.mode_unsupported`, `window.size_invalid`
- `path.invalid`, `path.unsupported`
- `cache.dir_invalid`, `cache.dir_unavailable`
- `scene.file_missing`, `scene.malformed`, `scene.unsupported`, `scene.property_unsupported`,
  `scene.property_invalid`, `scene.node_parent_missing`, `scene.node_path_missing`,
  `scene.owner_path_invalid`, `scene.instance_invalid`, `scene.reference_invalid`,
  `scene.connection_target_missing`, `scene.connection_invalid`
- `resource.path_invalid`, `resource.file_missing`, `resource.malformed`, `resource.unsupported`,
  `resource.format_unsupported`, `resource.type_unsupported`, `resource.type_mismatch`,
  `resource.dependency_missing`, `resource.dependency_cycle`, `resource.property_invalid`,
  `resource.property_unsupported`, `resource.binary_compressed`,
  `resource.binary_format_unsupported`, `resource.binary_flag_unsupported`,
  `resource.binary_script_unsupported`, `resource.binary_variant_unsupported`,
  `resource.binary_malformed`, `resource.binary_table_invalid`,
  `resource.binary_duplicate_id`, `resource.binary_reference_invalid`
- `scenario.file_missing`, `scenario.malformed`, `scenario.schema_unsupported`,
  `scenario.action_unknown`, `scenario.variable_missing`, `scenario.target_not_found`,
  `scenario.target_invalid`, `scenario.property_unsupported`, `scenario.method_unsupported`,
  `scenario.argument_invalid`, `scenario.class_unsupported`,
  `scenario.tree_invalid`, `scenario.internal`
- `capture.name_invalid`, `capture.name_duplicate`, `capture.target_unsupported`,
  `capture.target_invalid`, `capture.path_invalid`, `capture.render_failed`,
  `capture.encode_failed`, `capture.write_failed` (shared by scenario capture sidecars and CLI movie output)
- `viewport.composition_cycle` (SubViewport `ViewportTexture` display dependencies form a cycle)
- `viewport.limit_exceeded` (more than 32 SubViewports or more than 64,000,000 total
  SubViewport render-target pixels)
- Audio source import and playback diagnostics: `audio.malformed`, `audio.unsupported_format`,
  `audio.unsupported_container`, `audio.limit_exceeded`, `import.option_unsupported`,
  `import.sidecar_malformed`, `import.cache_failed` (no import cache directory or an atomic
  cache write failure, exit 1), and `audio.effect_unsupported` (unsupported `AudioEffect*`
  resources or `AudioBusLayout` effect properties)
- `config.malformed`, `variant.malformed`, `container.type_mismatch`,
  `container.index_out_of_range`, `variant.type_unsupported`
- `io.read_failed`, `io.write_failed`
- GDScript and scripting codes: `script.abstract_instantiation`, `script.analyze_error`,
  `script.annotation_inapplicable`, `script.annotation_invalid`, `script.annotation_unknown`,
  `script.base_unsupported`, `script.builtin_unsupported`, `script.compile_error`,
  `script.external_unavailable`, `script.file_missing`, `script.function_missing`,
  `script.inheritance_cycle`, `script.inheritance_invalid`, `script.instantiate_failed`,
  `script.limit_exceeded`, `script.load_failed`, `script.module_missing`,
  `script.native_argument_invalid`, `script.native_class_not_constructible`,
  `script.native_class_unsupported`, `script.native_member_unsupported`, `script.parse_error`,
  `script.path_invalid`, `script.printerr`, `script.push_error`, `script.push_warning`,
  `script.runtime_error`, `script.unsupported_feature`, and `script.utility_unsupported`.
  `script.printerr`/`script.push_error`/`script.push_warning` are nonfatal runtime diagnostics
  (severity `error`/`warning`); other runtime errors abort the active script call/coroutine and
  return the Godot default result while engine execution continues (exit status 0). Fatal
  parse/analyze/compile/load/limit failures exit 1; unsupported language/native/built-in/utility
  requests exit 3.
- GDScript warnings use `script.warning_<setting>` with project level `0` ignore, `1` warning,
  or `2` error (error escalates to a fatal load failure). `core/gdscript_warnings.blood` carries
  the pinned 52-entry Godot 4.9 warning setting/code/default-level table used for project
  configuration and annotation validation; the analyzer currently emits these 27 warning
  settings: `assert_always_false`, `assert_always_true`, `empty_file`, `incompatible_ternary`,
  `inferred_declaration`, `integer_division`, `narrowing_conversion`, `onready_with_export`,
  `redundant_await`, `return_value_discarded`, `shadowed_global_identifier`,
  `standalone_expression`, `standalone_ternary`, `unassigned_variable`,
  `unassigned_variable_op_assign`, `unreachable_code`, `unreachable_pattern`,
  `unsafe_call_argument`, `unsafe_cast`, `unsafe_method_access`, `unsafe_property_access`,
  `untyped_declaration`, `unused_local_constant`, `unused_parameter`,
  `unused_private_class_variable`, `unused_signal`, and `unused_variable`. Table entries not
  in that list are accepted in warning settings and `@warning_ignore*` annotations but are not
  emitted.
- Autoload/project scripting startup codes: `project.autoload_unsupported_type`,
  `project.autoload_name_invalid`, `project.autoload_duplicate`, `autoload.file_missing`, and
  `autoload.base_invalid`.

 Failures never emit a success trace or report success. The runtime reads project files and
 writes only its isolated cache directory; it never writes to the project directory, Godot's
 editor cache, or user data. Project `res://` reads reject regular files and directory segments
 whose resolved target escapes the project root with `path.invalid` (or
 `resource.path_invalid` for resource loads).

## Project settings, VFS, and user data

- `project.godot` is parsed with `ConfigFile` syntax and must contain an integer top-level
  `config_version=5`; other versions report `project.config_unsupported` (exit 3), and malformed
  ConfigFile text reports `project.malformed` (exit 1) with line information where available.
  Settings values are typed: `application/config/name` and `custom_user_dir_name` must be
  strings, `use_custom_user_dir` must be a bool, and `run/main_scene` must be a `res://` file
  path (UID main scenes report `project.setting_unsupported`). Unknown settings remain available
  through lookup.
- Lookup uses full slash-separated keys (`ProjectSettings.get_setting` and
  `has_setting`). Top-level `config_version` is excluded, so looking it up returns the caller's
  default. Built-in defaults are returned when a setting is absent: name `""`, features an empty
  `PackedStringArray`, custom-user flags false and `""`, and main scene `""`. A missing main scene
  setting is allowed at parse time; selection fails later with `project.main_scene_missing`
  unless `--scene` is supplied.
- `res://` maps to a read-only view of the project root. Valid relative paths contain no empty,
  `.` or `..` segments and no backslashes.
- `user://` maps to the Godot-compatible per-project user directory. On macOS the data root is
  `$HOME/Library/Application Support` with engine directory `Godot`; on Linux it is an absolute
  `$XDG_DATA_HOME`, else `$HOME/.local/share` (falling back to absolute
  `$XDG_CONFIG_HOME`/`$HOME/.config` when the home root is unavailable), with engine directory
  `godot`. By default the directory is `<data>/<engine>/app_userdata/<safe project name>`.
  When `use_custom_user_dir` is true and the project name is non-empty, a non-empty safe
  `custom_user_dir_name` is used directly as `<data>/<safe custom name>`; an empty custom name
  falls back to the safe project name, and an empty project name uses
  `<data>/<engine>/app_userdata/[unnamed project]`.
- Safe names implement Godot's `OS.get_safe_dir_name` rules: strip edge whitespace, replace
  `: * ? " < > |` (and `/ \` unless paths are allowed) with `-`, map `.` to `dot` and `..` to
  `twodots` for plain names, collapse `//`, replace `..` with `-` and normalize backslashes for
  path-capable custom names, and trim trailing periods.
- Scenario trace paths never leak host roots: `resolve_path` returns `<project>/...`,
  `<data>/<engine>/...` (with the engine segment normalized), or `<data>/<custom>/...`. Invalid
  `res://`/`user://` relative paths report `path.invalid`; other schemes report
  `path.unsupported`.
- `application/config/features` must be a `PackedStringArray` (`project.setting_invalid`
  otherwise). Version tags up to the `4.9` feature level and `"GL Compatibility"` are accepted;
  newer versions (`"4.10"`, `"5.0"`), malformed version tags, and unknown renderer tags report
  `project.feature_unsupported` (exit 3).
- Presentation settings are validated for stable diagnostics: viewport size defaults to
  `1152x648` and must be positive within dimension/pixel limits (`project.setting_invalid`);
  `rendering/environment/defaults/default_clear_color` defaults to `Color(0.3, 0.3, 0.3, 1)` and
  requires finite channels in `0..1`; `rendering/viewport/transparent_background` defaults false.
  Supported display/window settings are `display/window/size/viewport_width` and
  `viewport_height`, `display/window/size/window_width_override` and `window_height_override`
  (non-negative, at most `16384` per axis, and falling back to the viewport size when `0`;
  resolved window dimensions obey the same pixel cap), `display/window/size/mode` (`0..3`,
  default `0`; exclusive fullscreen `4` fails `project.setting_unsupported`), and boolean
  `display/window/size/resizable` (`true` default), `borderless` (`false` default), and
  `always_on_top` (`false` default). Stretch settings are `display/window/stretch/mode`
  (`"disabled"` default, `"canvas_items"`, `"viewport"`), `display/window/stretch/aspect`
  (`"ignore"`, `"keep"` default, `"keep_width"`, `"keep_height"`, `"expand"`), and
  `display/window/stretch/scale` (finite positive number, default `1.0`); invalid values report
  `project.setting_invalid`, while explicit `display/window/stretch/scale_mode` reports
  `project.setting_unsupported` because integer scaling is not supported. The window title comes
  from `application/config/name`.
  Supported rendering settings are `rendering/environment/defaults/default_clear_color`,
  `rendering/viewport/transparent_background`,
  `rendering/textures/canvas_textures/default_texture_filter` (`0..3`, default `1` linear),
  `rendering/textures/canvas_textures/default_texture_repeat` (`0..2`, default `0` disabled),
  `rendering/2d/snap/snap_2d_transforms_to_pixel` (bool, default `false`), and
  `rendering/2d/snap/snap_2d_vertices_to_pixel` (bool, default `false`). Invalid values report
  `project.setting_invalid`. Audio mix rate is taken from `audio/driver/mix_rate` (default
  `44100`, valid range `1..192000`) and the default bus layout path from
  `audio/buses/default_bus_layout` (default `res://default_bus_layout.tres`, an empty string or
  safe `res://` path); the default layout loads at startup when present and a missing default
  file leaves the Master bus graph unchanged. Any other explicit `display/`, `rendering/`, or
  `audio/` setting that could affect output fails with `project.setting_unsupported` (exit 3).
  Unknown settings outside those namespaces, such as the oracle fixture's
  `[editor] movie_writer/mix_rate`, remain available through lookup.
- Project `[input]` sections define `InputMap` actions. Each action dictionary may carry a
  finite `deadzone` (default `0.2`) and an `events` array of `Object(InputEvent...)` entries;
  actions without `events` are skipped, matching Godot. `InputEventKey` supports `device`
  (default `16`; `0` normalizes to the keyboard device), `keycode`, `physical_keycode`,
  `key_label`, `location`, and `shift_pressed`/`alt_pressed`/`ctrl_pressed`/`meta_pressed`
  modifier flags (bit masks `1<<25`, `1<<26`, `1<<28`, `1<<27`). `InputEventMouseButton` supports
  `device` (default `32`; `0` normalizes to the mouse device), `button_index` (`1..9`), and the
  modifier flags. `InputEventMouseMotion` supports `device`/modifiers. Other `InputEvent`
  classes fail project load with `project.input_event_unsupported` (exit 3), and malformed
  actions, deadzones, or event properties fail with `project.setting_invalid`. Only
  project-defined actions are loaded; built-in `ui_*` actions and `InputEvent` resources are not
  synthesized.

## Autoload singletons

- Project `[autoload]` and `[autoload_prepend]` entries are parsed in Godot startup order:
  reversed `[autoload_prepend]` declaration order first, then `[autoload]` declaration order.
  Each entry target must be a `.gd` script or a PackedScene (`.tscn`, `.scn`, or `.res`, binary
  where supported) under `res://`; other targets report `project.autoload_unsupported_type`
  (exit 3). The leading `*` marker exposes the object as a script global (`Name="*res://..."`);
  without `*` the node is still installed at `/root/<Name>` with normal lifecycle but is not a
  script identifier. Scene autoload roots are renamed to the autoload key.
- Autoload names must be non-keyword ASCII identifiers without collisions against other
  autoloads, cached `class_name` globals, native classes, or built-in globals
  (`project.autoload_name_invalid`, `project.autoload_duplicate`, including duplicate keys in one
  section). Invalid paths/values report `project.setting_invalid`; missing targets report
  `autoload.file_missing`; scripts and scene roots must extend a supported instantiable `Node`
  class (`autoload.base_invalid`). Script compile, property/connection, and scene load errors
  propagate their normal stable diagnostics.
- Startup is transactional. Every declaration, target, script, and scene is validated before
  any autoload node, singleton global, or main-scene node is exposed; failures exit nonzero with
  no trace output and leave the project tree unchanged. Before the main scene is loaded, all
  autoload scripts compile with singleton bindings available, so autoloads can reference later
  autoloads and cached global classes and main scripts see all autoload globals from their first
  compile.
- Autoloads are attached under a synthetic `/root` Window node and enter/ready in Godot order
  before the main scene loads at `/root/<Main>`: all autoloads receive enter-tree callbacks in
  startup order, then all receive ready callbacks (children before parents), then the main
  scene's `script_loaded`/enter/ready/node_added events follow. `_process`/`_physics_process`
  order is pre-order from `/root`, so autoloads process before the main scene. `queue_free` on an
  autoload runs its exit-tree callbacks at the normal pending-free flush point. As with the
  oracle driver's logger timing, pre-trace `_init`, parented (`18`), and scene-instantiated
  (`20`) script output is suppressed from scenario traces.
- Supported-surface metadata records `autoload_project_settings` and the
  `autoload-singletons` flag, with oracle-derived goldens (`autoload-order`,
  `autoload-dependencies`) and Bloodot-runtime diagnostic goldens (`autoload-no-global` plus
  transactional startup-failure cases `autoload-invalid-duplicate`, `autoload-invalid-path`,
  `autoload-invalid-missing`, `autoload-invalid-base`, `autoload-invalid-compile`, and
  `autoload-invalid-scene`). Limitations: validation is stricter than Godot's error-recovery
  startup (invalid autoload declarations reject startup instead of continuing), only supported
  script/PackedScene targets and supported node base classes are accepted, and `@tool`/editor-only
  autoload behavior is not implemented.

## GDScript scripting

- **Front end and execution model.** `bloodot.scripting` is a pure-Blood package with no host
  capabilities or FFI: UTF-8 lexer with spans, recursive-descent parser with bounded AST,
  static analyzer and gradual type checker, warning engine, compiler to a deterministic internal
  bytecode module, module serializer, and a VM with explicit locals, captures, call frames, and
  instruction budgets. Script output, diagnostics, resource loading, native calls, and value
  formatting enter through the narrow injected `ScriptHost` interface; native property/method
  dispatch uses the shared pure `bloodot.binding` layer used by scenario actions. There is no
  JIT, native code generation, host-thread execution, file watcher, or hot reload; `reload()`
  performs an explicit deterministic recompile. Compiled modules are content-addressed cache
  entries keyed by source/path metadata.
- **Supported syntax and semantics.** GDScript indentation blocks, line continuations, comments,
  integer (`_`, hex, binary) and float literals, escaped/raw/triple strings, `&"StringName"` and
  `^"NodePath"` literals, arrays/dictionaries (typed and untyped), `const`, `enum` (named and
  anonymous), `class_name`, `extends` native/script bases, inner classes, member/local/static
  variables, properties with getter/setter blocks, typed and untyped functions with default and
  vararg arguments and return paths, static methods, abstract classes/methods, `_init`/
  `_static_init`, operators (arithmetic, integer/float division and modulo semantics, power,
  bitwise, shifts, comparisons, logical, ternary), `is`/`as` casts, `in`, indexing and slicing,
  `if`/`elif`/`else`, `while`, `for` over arrays/ranges/dictionaries, `match` with literal,
  array/dictionary, wildcard, guard, and binding patterns, `break`/`continue`, lambdas with
  capture/reassignment semantics, `self`/`super`, `_to_string`, `assert`, and script `signal`
  declarations with `connect`/`disconnect`/`emit`/`is_connected`/`has_connections`/
  `get_connections`. Gradual typing converts typed assignments/calls and reports statically
  invalid operations with stable analyzer diagnostics; untyped runtime failures abort only the
  active call.
- **Coroutines and `await`.** `await` is deterministic coroutine suspension/resumption:
  awaiting a signal registers a continuation resolved when the signal fires; awaiting a coroutine
  resumes with its return value; frame signals resume at the same phase as Godot. Suspended
  coroutine state is per owner, bounded, and cancelled/released when the owner is freed or its
  script instance is replaced. Invalid coroutine states report normalized runtime diagnostics;
  resumed errors preserve caller frames in `script_backtrace`. Signal emission honors connection
  flags (`CONNECT_DEFERRED`, `CONNECT_ONE_SHOT`, `CONNECT_REFERENCE_COUNTED`), bound arguments,
  reentrancy, and disconnect-on-free.
- **Built-in values, utilities, and global enums/constants.** Supported built-in value types are
  `bool`, `int`, `float`, `String`, `StringName`, `NodePath`, `Vector2`, `Vector2i`, `Vector3`,
  `Vector3i`, `Vector4`, `Vector4i`, `Rect2`, `Transform2D`, `Color`, `Array`, `Dictionary`,
  `PackedByteArray`, `PackedInt32Array`, `PackedInt64Array`, `PackedFloat32Array`,
  `PackedFloat64Array`, `PackedStringArray`, `PackedVector2Array`, `PackedVector3Array`,
  `PackedVector4Array`, `PackedColorArray`, `Callable`, and `Signal`. Constructors, constants,
  members, static/method dispatch, operators, typed-container checks, packed array copy
  boundaries, conversions, iteration, truthiness/equality, formatting, and `_to_string` hooks
  follow the pinned extension-API metadata (`metadata/godot_extension_api.json`) for the
  implemented subset. Supported global utilities include printing and diagnostics (`print`,
  `prints`, `printt`, `printraw`, `printerr`, `push_error`, `push_warning`), `range`, `str`,
  `len`, type/conversion/instance helpers, assertions, and common math helpers (see
  `supported_utilities` in `metadata/supported_surface.json` for the live list). All 22 pinned
  global enums (including `Error`, `Key`, `MouseButton`, `Variant.Type`, and `Variant.Operator`)
  and all 15 pinned global constants (`PI`, `TAU`, `INF`, `NAN`, and integer limits) are resolved
  from the extension-API baseline; enum values work as bare constants (for example `TYPE_INT`)
  and qualified member access (`Error.OK`). Metadata-known but unimplemented built-ins, methods,
  and utilities fail explicitly with `script.builtin_unsupported`/`script.utility_unsupported`
  (exit 3) instead of silently succeeding; unknown names follow ordinary script diagnostics.
  `Signal` values support constructors (`Signal()` and `Signal(object, name)`), `get_name`,
  `get_object`, `get_object_id`, `is_null`, `has_connections`, `is_connected`,
  `get_connections`, `connect`, `disconnect`, and `emit`.
- **Annotations.** Parsed and validated annotations are `@export` and export variants
  (`@export_category`, `@export_color_no_alpha`, `@export_dir`, `@export_enum`,
  `@export_exp_easing`, `@export_file`, `@export_flags` and 2D/3D navigation/physics/render flag
  variants, `@export_global_dir`, `@export_global_file`, `@export_group`, `@export_multiline`,
  `@export_node_path`, `@export_placeholder`, `@export_range`, `@export_storage`,
  `@export_subgroup`), `@abstract`, `@tool`, `@icon`, `@rpc`, `@onready`, `@static_unload`,
  `@warning_ignore`, `@warning_ignore_start`, and `@warning_ignore_restore`. Argument counts,
  string-literal shapes, target kinds, `@rpc` option strings (`any_peer`, `authority`,
  `call_local`, `call_remote`, `reliable`, `unreliable`, `unreliable_ordered`), `@warning_ignore`
  setting names, `@onready` on non-Node classes/static variables, and abstract-function
  placement are validated with `script.annotation_*`/`script.analyze_error` diagnostics.
  `@tool` metadata is parsed/reflected only and editor hint is false at runtime; `@rpc` metadata
  is validated and exposed through `get_rpc_config()` but RPC transport/execution is out of
  scope. Export metadata is retained for reflection and scene property overrides.
- **Script resources and attachment.** `.gd` files load read-only as `GDScript`/`Script`
  resources through the transactional loader with `.gd.uid` sidecars, UID/path resolution,
  relative/external dependency tracking, content-addressed cache entries, and shared resource
  identity. Script resources expose `get_source_code`, `set_source_code`, `has_source_code`,
  `reload`, `get_base_script`, `get_instance_base_type`, `get_global_name`, `is_abstract`,
  `is_tool`, `can_instantiate`, `has_script_method`, `has_script_signal`, `instance_has`,
  `get_script_method_list`, `get_script_property_list`, `get_script_signal_list`,
  `get_script_constant_map`, `get_rpc_config`, and `new`, plus `source_code`,
  `resource_path`, `resource_name`, and `resource_scene_unique_id` properties.
  Objects expose `get_script`/`set_script`; attaching, replacing, or clearing a script validates
  the native base, initializes member slots, applies defaults and scene property overrides in
  Godot order, merges script/native reflection, invalidates old callables/coroutines, and
  releases old script state. Scene/resources may reference external `.gd` scripts through
  `script`/`ExtResource`; script declarations are validated before scene property overrides and
  stored connections are accepted. Embedded script payloads and script classes in binary
  resources remain explicit unsupported diagnostics (`resource.binary_script_unsupported`).
- **Global class cache.** `class_name` globals come exclusively from the project's read-only
  `.godot/global_script_class_cache.cfg` (fields: class, path, base, language, abstract, tool).
  Bloodot never scans `.gd` sources to synthesize missing globals and never reads or writes
  other `.godot` editor/import/UID caches. A missing or malformed cache leaves the global
  registry empty and produces Godot-compatible undeclared-identifier failures on references;
  stale entries are trusted as Godot trusts them and fail on the referenced path/base instead of
  being silently repaired. Global classes and autoload globals are registered before dependent
  scripts compile. The complete/missing/malformed/stale/abstract/scenes cases are covered by
  `global-classes-*` scenarios.
- **`preload` and `load`.** `preload("...")` is resolved at compile time with literal path
  validation and transactionally caches the target; missing files fail with the Godot preload
  `script.parse_error` message, unsupported resource extensions fail with
  `script.unsupported_feature` (exit 3) or `script.parse_error` depending on the extension.
  Supported preload/load targets are `.gd`, `.tres`, `.tscn`, `.res`, `.scn`, image sources, and
  audio sources. `load("...")` resolves at runtime through the same loader and content-addressed
  cache, returns `null` and emits a nonfatal `script.load_failed` runtime diagnostic on
  missing/failed resources, and shares resource identity with preloads and scene references.
  Relative paths, `res://`, UIDs, and path fallback follow the existing resource rules.
- **Lifecycle, process, and input callbacks.** Node-attached scripts receive `_init`,
  `_static_init` (once deterministically before first static/instance use), `_enter_tree`,
  `_ready`, `_exit_tree`, `_notification`, `_process`, `_physics_process`, `_input`,
  `_shortcut_input`, `_unhandled_key_input`, and `_unhandled_input` in the existing tree
  lifecycle/frame order. Process/physics callbacks honor process mode, pause state, priority,
  and auto-enable rules; input callbacks receive deterministic queued/injected
  `InputEventKey`/`InputEventMouseButton`/`InputEventMouseMotion`/focus events through
  `bloodot.binding`. `@onready` initializes after tree entry; `%UniqueName` and `$Path` lookups
  resolve scene nodes; script-created nodes, deferred calls, signal flushes, pending frees, and
  script presentation/audio changes use the same lifecycle seam. Pre-trace `_init`, parented
  (`18`), and scene-instantiated (`20`) output is suppressed in scenario traces to match the
  oracle logger timing.
- **Runtime errors, warnings, and deterministic limits.** Nonfatal runtime errors emit
  `script_diagnostic` plus `script_backtrace` (innermost first with `res://` paths, line, column,
  and function), abort only the current function/coroutine, return the Godot default result, and
  keep exit status 0. Fatal parse/analyze/compile/load and unsupported requests are
  transactional and exit 1 or 3 as documented. Deterministic limits are
  `MAX_SOURCE_BYTES = 1_048_576`, `MAX_TOKENS = 131_072`, `MAX_AST_DEPTH = 128`,
  `MAX_AST_NODES = 65_536`, `MAX_SCRIPT_CLASSES = 256`, `MAX_SCRIPT_DEPENDENCIES = 64`,
  `MAX_SCRIPT_DIAGNOSTICS = 128`, `MAX_CALL_DEPTH = 64`, `MAX_STEPS = 100_000`,
  `MAX_COROUTINE_FRAMES = 64`, and `MAX_COROUTINES_PER_OWNER = 16`; breaches report
  `script.limit_exceeded` (exit 1 for load/compile; nonfatal runtime bounds report through
  diagnostics) without trapping or publishing partial compiled scripts. Warning configuration,
  directives, emitted warning settings, and diagnostic codes are listed under Diagnostics.

## Text scenes, resources, and UIDs

- `.tres` documents use `[gd_resource type="..." format=3|4]` (format 3 and 4 are accepted;
  other versions report `resource.format_unsupported`). The resource type must be non-empty and
  supported; supported resource classes include `Resource`, `Gradient`, `PackedScene`,
  `TileSet`, `TileSetAtlasSource`, `ViewportTexture`, images/textures, audio stream/layout
  resources, `Animation`, `AnimationLibrary`, `AnimationTree` graph resources
  (`AnimationNode`, `AnimationRootNode`, `AnimationNodeSync`, `AnimationNodeAnimation`,
  `AnimationNodeBlendTree`, `AnimationNodeOutput`, `AnimationNodeBlend2`, `AnimationNodeBlend3`,
  `AnimationNodeAdd2`, `AnimationNodeAdd3`, `AnimationNodeSub2`, `AnimationNodeTimeScale`,
  `AnimationNodeTimeSeek`, `AnimationNodeOneShot`, `AnimationNodeTransition`,
  `AnimationNodeStateMachine`, `AnimationNodeStateMachinePlayback`, and
  `AnimationNodeStateMachineTransition`). Header `uid="..."` values are
  canonicalized with Godot's historical base-34 UID encoding (including the `z`/`9` digit
  overlap); malformed UID text is ignored as absent for fallback purposes.
- `.tscn` documents use `[gd_scene format=3|4]`, a root `[node name="..." type="Node"]` section,
  optional child/override/instance node sections, optional `ext_resource`/`sub_resource`
  sections, and optional `[connection ...]` sections. Nodes may carry `parent`, `owner`, `index`,
  `groups`, and `instance=ExtResource("id")`; node classes are `Node`, `Node2D`, `Sprite2D`,
  `Camera2D`, `CanvasLayer`, `SubViewport`, `Timer`, `AudioStreamPlayer`, `TileMapLayer`,
  `AnimationPlayer`, and `AnimationTree`.
  Supported audio stream properties and methods are listed under "Audio streams" below.
  Supported node properties include the base `Node` properties (`metadata/*`,
  `unique_name_in_owner`, `scene_file_path`, `name`, `owner`, `process_mode`,
  `process_priority`, `process_physics_priority`), `CanvasItem` visibility/modulate/ordering
  properties, the `Node2D` position/rotation/rotation_degrees/scale/skew and global transform
  properties, the `Sprite2D` texture/centered/offset/flip_h/flip_v/hframes/vframes/frame/
  frame_coords/region_enabled/region_rect/region_filter_clip_enabled properties, the `Camera2D`
  enabled/zoom/offset/anchor_mode/ignore_rotation properties, the `CanvasLayer` layer/visible/
  offset/rotation/scale/transform/follow_viewport_enabled/follow_viewport_scale properties, the
  `Viewport` `transparent_bg` and `SubViewport` `size`/
  `render_target_update_mode` properties, the `TileMapLayer` tile_set/tile_map_data/enabled/
  occlusion_enabled/y_sort_origin/x_draw_order_reversed/rendering_quadrant_size/collision_enabled/
  use_kinematic_bodies/collision_visibility_mode/physics_quadrant_size/navigation_enabled/
  navigation_visibility_mode properties, the `Timer`
  wait_time/autostart/one_shot/paused/process_callback/ignore_time_scale properties, and the
  `AudioStreamPlayer` stream/volume_db/volume_linear/pitch_scale/playing/autoplay/stream_paused/
  bus/max_polyphony/mix_target/playback_type properties, and the `AnimationPlayer` /
  `AnimationMixer` animation properties (active, deterministic, reset_on_save, root_node,
  root_motion_track, root_motion_local, audio_max_polyphony, callback_mode_*,
  current_animation, assigned_animation, autoplay, current_animation_length,
  current_animation_position, playback_auto_capture*, playback_default_blend_time, speed_scale,
  movie_quit_on_finish, clear_cache_on_stop, and dynamic `libraries/<name>`), and the
  `AnimationTree` properties (`tree_root`, `advance_expression_base_node`, `anim_player`, and
  dynamic `parameters/...`). Numeric and vector node values are
  quantized to Godot's f32 `real_t` precision. Embedded
  `Image.data` dictionaries and `ImageTexture.image` resources load and save through
  resource property reflection. Nested scenes
  instantiate with local property/metadata/name overrides, default ownership (outer root for
  top-level nodes, nested root for inner nodes), explicit owner validation, group unions,
  first-wins owner-scoped unique names, instantiation order/index moves, and `scene_file_path`
  set only on scene/instance roots. A loaded scene produces a `PackedScene` resource that holds
  its dependency handles; `load_scene_node` validates the whole template before committing and
  returns the composed tree with retained metadata/bind resources. Invalid parent/override/owner
  paths, unknown/unsupported node properties or classes, scene node nesting beyond 256 levels,
  invalid instance references, and missing
  connection endpoints fail explicitly (`scene.node_parent_missing`, `scene.node_path_missing`,
  `scene.owner_path_invalid`, `scene.instance_invalid`, `scene.connection_target_missing`,
  `scene.property_unsupported`, `scene.property_invalid`, `scene.unsupported`, `scene.malformed`)
  without producing a partial tree. Text Variant parsing accepts the documented constructors
  (`Vector*`, `Transform2D`, `Color`, `NodePath`, `Array`, `Dictionary`, `Packed*Array`,
  `ExtResource`, `SubResource`, and `Callable()` for the null callable). Stored connections attach to the
  source node with their
  effective flags (`2 | declared | 32`), target node id, signal, method, binds, and unbinds.
- Document sections: `ext_resource` declarations (`id`, `type`, `path`, optional `uid`) must
  precede `sub_resource`, `resource`/`node`, and `connection` sections; `sub_resource`
  declarations (`id`, `type`) must precede `resource`/`node` and connections; the `resource`
  section takes no attributes; a root node requires `name` and either `type` or `instance`;
  non-root nodes require `parent` and either `type`, `instance`, or neither (override);
  connections require `signal`, `from`, `to`, and `method` and accept `flags`, bracketed `binds`,
  and `unbinds`; property assignments inside connections are rejected. Property assignments
  accept quoted/escaped keys and dotted names, preserve comments and blank lines, and support
  multi-line bracketed values. Attribute strings decode `\b`, `\f`, `\n`, `\r`, `\t`, `\"`,
  `\\`, `\uXXXX`, and `\UXXXXXX` escapes with scalar validation; Variant strings additionally
  support surrogate pairs. `ExtResource("id"|int)` and `SubResource(...)` references resolve
  against the document's declarations; unknown or malformed references report
  `resource.malformed`/`scene.malformed`.
- Audio source resources load from `res://` `.wav` and `.flac` files through `load_resource`
  (and audio `.import` sidecars beside them). The returned `AudioStreamWAV` or synthetic
  `AudioStreamFLAC` resource exposes `data`, `format`, `loop_begin`, `loop_end`, `loop_mode`,
  `mix_rate`, and `stereo` properties, `get_length()`, and the matching getters/setters.
- Supported resource properties and defaults: `resource_local_to_scene` (`false`),
  `resource_path` (`""`), `resource_name` (`""`), and `resource_scene_unique_id` (`""`);
  `Gradient` adds `offsets` (`[0.0, 1.0]`), `colors` (black, white), `interpolation_mode` (`0`),
  and `interpolation_color_space` (`0`). Assignments validate and convert values into the
  property's Godot type (including `StringName` to string, `PackedFloat64Array`/numeric arrays
  to `PackedFloat32Array`, and `Color` arrays to `PackedColorArray`). Unknown properties report
  `resource.property_unsupported`; invalid value types report `resource.property_invalid`.
  `metadata/*` accepts arbitrary Variant values and preserves dotted metadata keys.
- UID resolution builds an in-memory index per loader run by scanning project files in sorted
  order while skipping `.godot` and `.git`. Each `<file>.uid` sidecar contributes its first line;
  each `.tres`/`.tscn` contributes a header `uid="..."`. An external resource's declared `uid`
  wins over its declared `path` when indexed; unknown or invalid UIDs fall back to the declared
  path, and relative paths resolve against the referring resource's directory. The loader is
  read-only against `res://`: it creates no files, does not modify `.godot`, never reads Godot's
  editor UID cache, and stores the UID index only in memory for that run.
- Resource loading is transactional. Dependencies, subresources, and properties are parsed and
  staged before any cache entry or existing object is changed; a failure discards all staged
  objects and leaves cached resources, existing objects, and reference counts untouched.
  Successful loads commit cache entries (non-owning) and apply properties atomically. Loaded
  resources are shared by cache key (`res://path` or `res://path::sub_id`), cache lookups ignore
  handles to freed objects, and `load_resource` returns a handle holding one temporary reference.
- `RefCounted` objects use explicit retain/release counts; storing an object in a property,
  metadata value, array, or dictionary retains it, overwriting releases it, and freeing an object
  releases its owned references recursively. `WeakRef` does not retain its target and returns
  null after the target is freed; `is_instance_valid` observes stale handles as false.
- `Resource.duplicate()` is shallow: it copies regular properties and metadata into a new
  built-in resource with empty `resource_path` and `resource_scene_unique_id`; `is_built_in()`
  is true for empty paths and subresource paths containing `::`.
- Packed-array properties use copy-on-get and copy-on-set boundaries: `resource_get_property`,
  `Object.get`, and `Gradient.get_offsets`/`get_colors` return independent copies, so mutating a
  returned `Packed*Array` does not change the resource until it is assigned back; assigning a
  packed array stores a copy, so later mutation of the source value does not change the resource.
  `Array` and `Dictionary` handles keep their shared/aliasing semantics.
- Reflection through `Object.get`/`set` uses Godot-style conversions for supported properties:
  truthiness for `bool`, numeric parsing/truncation for `int`, stringification and
  `StringName`/`NodePath` conversion for `String`, array/packed conversion for
  `PackedFloat32Array`/`PackedColorArray`, and empty packed arrays when a scalar is assigned to
  a packed property. Unknown properties report `scenario.property_unsupported`; invalid
  arguments report `scenario.argument_invalid`.

## Binary scenes and resources

- Uncompressed `RSRC` binary `.res` and `.scn` files use Godot 4.9's format version 6 with
  named scene IDs and UIDs enabled. Both little- and big-endian headers are accepted, and the
  `FORMAT_FLAG_REAL_T_IS_DOUBLE` flag selects 32-bit or 64-bit scalar/vector real payloads;
  fixed-width `PackedFloat32`/`Color` arrays stay 32-bit. Header UIDs join the same UID index as
  text resources, and external resources/subresources share dependency resolution, cycles,
  class validation, cache identity (`res://path` and `res://path::scene_unique_id`), and
  transactional rollback with text loading. Binary main scenes run through the same project,
  scenario, and cache paths, with raw binary bytes included in source hashes.
- Binary PackedScene `_bundled` data decodes into the same node/property/connection template
  surface as `.tscn`: node classes, properties, nested instances, overrides, owners, groups,
  unique names, index ordering, stored connections and binds. Binary resources support the same
  Variant types as text resources for the supported property surface, including `Rect2` and
  `Transform2D` presentation values.
- Binary presentation resources and scenes are validated against the same supported class,
  property, value-type, and member surface as text. `Sprite2D`, `Camera2D`, `CanvasLayer`,
  `Viewport`/`SubViewport`, `ViewportTexture`, image/texture resources, WAV/FLAC streams,
  `AudioStreamPlayer`, and `AudioBusLayout` load with text-equivalent reflection, tree state,
  frame captures, and captured audio; UID references resolve to the same shared resources as
  path references.
- Compression/encryption (`RSCC`), newer format/engine versions, unknown or missing required
  flags, script-class flags and embedded `script` properties, unsupported Variant tags,
  truncated/malformed payloads, invalid/duplicate tables or IDs, out-of-range/legacy object
  references, unsupported classes/members/value types, and audio effect classes fail before
  any staged object, cache entry, or template is exposed, with the distinct
  `resource.binary_*`, `resource.type_*`, `resource.property_*`, `audio.effect_unsupported`,
  and `scene.*` codes above.

## Cache

- Bloodot caches parsed startup metadata in an isolated directory and never writes to the
  project tree or Godot's `.godot` editor cache. The default is `<OS cache root>/bloodot`
  (`std.sys.cache_dir()`, POSIX `$XDG_CACHE_HOME` or `$HOME/.cache`); `--cache-dir` overrides it
  and is rejected if it equals or lies inside the project. The resource UID index is derived in
  memory on each run and is not persisted; only startup metadata is written to this cache.
- Entries live at `<cache>/v1/<bloodot-version>/<kind>-<source-hash>.json`, where `kind` is `run`
  or `scenario` and the BLAKE3 source hash covers the selected main scene path, `project.godot`
  text, and the loaded scene or scenario text (length-prefixed). The JSON envelope carries
  `schema`, `runtime_version`, `kind`, `source_hash`, `payload_digest`, and `payload` (`run`
  caches project name, main scene, root node name/class; `scenario` caches project name and main
  scene with empty root fields). Validation checks every field, the payload digest, the expected
  main scene, and required root metadata.
- Missing or invalid entries are rebuilt from source. Writes use a temporary sibling file and
  atomic rename; corrupt, truncated, tampered, or version-mismatched entries are discarded and
  rebuilt on the next run. Cache reads/writes add no trace events, repeated runs are idempotent,
  and runs with distinct cache directories are isolated.
- Audio source imports use the same cache directory with a `BDAU` v1 envelope at
  `<cache>/v1/<bloodot-version>/import-audio-<blake3>.bin`. The key covers the source bytes,
  extension, and parsed `.import` options; corrupt, truncated, or wrong-key entries are discarded
  and rebuilt atomically without modifying the project. Supported sidecar options are
  `force/8_bit`, `force/mono`, `edit/loop_mode`, `edit/loop_begin`, `edit/loop_end`, and
  `compress/mode=0`; other options fail `import.option_unsupported` and malformed sidecars fail
  `import.sidecar_malformed`.

## Audio streams

- WAV and FLAC sources are decoded through Blood's `audio` and `flac` packages with explicit
  limits on source size, sample frames, decoded PCM bytes, channels (mono or stereo), bit depth,
  and sample rate (`192000` Hz maximum). `.wav` must be uncompressed 8/16/24/32-bit PCM or
  32-bit float with a supported container; `.flac` must be native FLAC, not OGG-framed FLAC.
  OGG, MP3, ID3-prefixed, ADPCM, wrong-container, truncated, and limit-exceeding sources fail
  with `audio.unsupported_container`, `audio.unsupported_format`, `audio.malformed`, or
  `audio.limit_exceeded`. WAV `smpl` loop chunks map to `loop_mode`/`loop_begin`/`loop_end`.
- `.wav.import` and `.flac.import` sidecars support `force/8_bit`, `force/mono`, `edit/loop_mode`,
  `edit/loop_begin`, `edit/loop_end`, and `compress/mode=0`; unsupported options or other
  compress modes report `import.option_unsupported`, and malformed sidecars report
  `import.sidecar_malformed`. Imports are content-addressed in the shared cache (see Cache) and
  never modify project files.
- Audio resources are `AudioStreamWAV` and the synthetic `AudioStreamFLAC` (Godot 4.9 has no
  `AudioStreamFLAC` class; Bloodot maps FLAC imports to a resource with WAV-compatible loop and
  playback properties). Both expose `data` (canonical PCM), `format` (`0` 8-bit, `1` 16-bit),
  `loop_begin`, `loop_end`, `loop_mode` (`0` disabled, `1` forward, `2` ping-pong, `3`
  backward), `mix_rate`, and `stereo`, plus their getters/setters and inherited
  `AudioStream.get_length()`. Streams store 16-bit PCM unless `force/8_bit` is set.
- `AudioStreamPlayer` exposes `stream`, `volume_db`, `volume_linear`, `pitch_scale`, `playing`,
  `autoplay`, `stream_paused`, `bus`, `max_polyphony`, `mix_target`, and `playback_type`
  properties; `play([from_position])`, `stop`, `seek(to_position)`, `is_playing`,
  `get_playback_position`, `has_stream_playback`, `get_stream`/`set_stream`,
  `set_playing`, `get_stream_paused`/`set_stream_paused`, `get_bus`/`set_bus`,
  `get_volume_db`/`set_volume_db`, `get_volume_linear`/`set_volume_linear`,
  `get_pitch_scale`/`set_pitch_scale`, `is_autoplay_enabled`/`set_autoplay`,
  `get_max_polyphony`/`set_max_polyphony`, `get_mix_target`/`set_mix_target`, and
  `get_playback_type`/`set_playback_type` methods; and the `finished` signal. Unsupported
  members such as `get_stream_playback` fail with `scenario.method_unsupported`. Volume and
  pitch use Godot f32 math and conversion rules. Players route through the named bus stored in
  `bus`; a missing bus falls back to the Master bus for mixing, while `get_bus()` reports
  `Master` for a name not present in the current bus graph, matching Godot.
- Text `AudioBusLayout` resources load through the resource loader and the project's
  `audio/buses/default_bus_layout` setting. Supported dynamic bus properties are
  `bus/<index>/name` (`StringName`), `send` (`StringName`), `volume_db` (float), `mute`, `solo`,
  and `bypass_fx` (bool); bus 0 is always named `Master`. `AudioServer` is available as a
  scenario object (`instantiate` / reflection) with the `bus_count` property and
  `get_bus_count`, `get_bus_index`, `get_bus_name`, `get_bus_send`, `set_bus_name`,
  `set_bus_count`, `set_bus_send`, `get_bus_volume_db`, `set_bus_volume_db`,
  `get_bus_volume_linear`, `set_bus_volume_linear`, `set_bus_mute`, `is_bus_mute`,
  `set_bus_solo`, `is_bus_solo`, `set_bus_bypass_effects`, `is_bus_bypassing_effects`,
  `add_bus`, `remove_bus`, `move_bus`, `set_bus_layout`, and `generate_bus_layout` methods.
  `AudioBusLayout` exposes `set_server_bus_layout` and `generate_from_server_bus_layout`.
  Mixing follows Godot's reverse-order bus processing, send fallback to Master for missing,
  forward, or self sends, f32 `db_to_linear` bus gains, solo-chain semantics (mute is ignored
  while any bus is soloed), and mute zeroing otherwise. Unsupported `AudioEffect*` resources and
  `bus/<n>/effect/<m>/*` properties fail at startup or resource load with
  `audio.effect_unsupported`; unknown bus properties fail with `resource.property_unsupported`.
- Live output uses the ambient `AudioSink` service: `AudioSink.Dummy` is the default no-device
  sink, `AudioSink.Memory` (`AudioSinkControl` for tests) provides a deterministic bounded
  asynchronous queue with overflow/drop/open-failure accounting, and `AudioSink.Live` is backed
  by the optional portable C shim in `runtime/audio_device.c` (macOS AudioQueue and Linux
  ALSA loaded dynamically, unavailable platforms report open failure). Windowed
  `--audio-driver system` runs open the sink at `audio/driver/mix_rate` with two channels and
  submit each frame's mixed block after the deterministic frame step; sink return values are
  ignored for engine state. Headless runs and `--audio-driver dummy` never open or submit to the
  ambient sink, so captures, playback/finished timing, and traces are identical when a device is
  absent, drops blocks, or fails to open.
- Playback is deterministic at fixed frames: every fixed frame mixes exactly
  `audio_mix_rate / fixed_fps` stereo output frames using `audio/driver/mix_rate` (default
  `44100`), independent of wall-clock time, and headless runs use a dummy sink with no audio
  device. The mixer mirrors Godot's `AudioServer` lookahead and resampler: 512-frame mix blocks
  with persistent leftovers across frames, a 64-frame lookahead delay, a 128-frame initial
  prefetch, cubic Hermite resampling against a fixed-point rate step, and exponential fade-out
  metadata when a stream ends. Playback position reports the decoded prefetch offset divided by
  the stream mix rate (0 when no playback is registered), `finished` is emitted during node
  processing of the frame after the playback ends, loop points wrap according to the loop mode,
  and `stream_paused` transitions `FADE_OUT_TO_PAUSE` to `PAUSED` and back on resume.
  Autoplay starts playback when the player enters the tree; `seek` while stopped is a no-op.
- `capture_audio` stages the cumulative mixed stereo output as canonical
  `wav_pcm_s32le` (44-byte RIFF/WAVE header, 32-bit signed little-endian stereo PCM) at the
  project mix rate, with each output frame quantized to Godot's 32-bit master representation
  (`20`-bit value shifted `11`). Trace metadata records `name`, `frame`, `sample_rate`,
  `channels`, `sample_count` (`frame * mix_rate / fixed_fps`), and `format`, never sample
  payloads. The Golden capture profile is `godot_png_wav_movie` (fixed `60` fps, mix rate
  `44100`, 32-bit stereo PCM WAV); the pinned oracle captures audio through Godot's PNG+WAV
  movie writer (`--write-movie` engine option plus `editor/movie_writer/mix_rate=44100` in audio
  fixtures so the movie writer's WAV rate matches the project mix rate). Infinite audio inputs
  are not supported; capture is bounded by the scenario's fixed frame count.

## TileMapLayer and tile sets

- Square single-cell atlas tile sets are supported through flattened `.tres` keys
  (`sources/<id>`, `<atlas_coords>/<alternative>/...`, `physics_layer_*`, `navigation_layer_*`),
  script/scenario reflection, and `TileMapLayer` scene nodes. `TileData` is returned as a live
  proxy object (`get_cell_tile_data`, `TileSetAtlasSource.get_tile_data`) whose mutation updates
  the owning atlas source; base alternative `0` rejects flip/transpose transforms.
- `TileMapLayer` cells store source id, atlas coordinates, alternative id, and transform flags;
  `tile_map_data` uses Godot format-0 packed records (2-byte header, 12 bytes per cell,
  little-endian). Cell updates/erasure/fixing, typed used-cell queries, cell data lookup,
  coordinate conversion, neighbor/surrounding queries, and runtime update notifications are
  exposed through the scenario and script binding surface.
- Tile rendering uses Godot's transformed destination-rect geometry (flips, transpose, tile
  modulation, z index, texture origin) inside the existing CanvasItem draw order, layer
  transforms, visibility/modulate, per-tile material fallback, texture filter/repeat, and
  captures. Tiles render after behind-parent children and before normal children; per-cell
  y-sort integration with sibling nodes and clipping are not implemented.
- TileSet physics layers feed static 2D physics colliders (collision layer/mask, priority,
  convex polygon points, constant linear velocity) and TileSet navigation layers feed
  `NavigationServer2D` regions (layer mask, edge connections, enter/travel costs) without editor
  baking. `use_kinematic_bodies`, one-way collision, and non-zero angular velocity report
  `tilemap.unsupported`.
- Deterministic limits: 256 sources, source ids `0..65535`, 4096 tiles per source, 64
  alternatives per tile, alternative ids `0..4095`, 4096 cells, 16 physics layers, 16
  navigation layers, 16 collision polygons per tile, 64 polygon points, 4096 physics shapes per
  layer, signed 16-bit cell coordinates, and atlas dimensions up to `65535`. Malformed data
  reports `tilemap.invalid_layer`, invalid tilesets/TileData report `tilemap.invalid_tileset`,
  unsupported modes report `tilemap.unsupported`, and over-limit requests report
  `tilemap.limit_exceeded`.
- Unsupported: non-square/stacked/offset tile shapes and layouts, multi-cell atlas tiles,
  tile animation/terrain/custom data/occluders/tile proxies/patterns/scene collection sources,
  `Rect2i`-returning `get_used_rect`/`get_tile_texture_region`, `physics_layer`
  material/layer-value helpers absent from the pinned Godot binding, and raw multi-cell
  `tile_map_data` byte order parity (Bloodot emits deterministic sorted cell order).
- `fixtures/tilemap` covers atlas sources, alternative tiles, transforms, multiple layers,
  rendering capture, reflection, physics/navigation queries, and diagnostics;
  `fixtures/tilemap-bad` covers malformed/unsupported scene/resource inputs. `tilemap-cells`
  and `tilemap-resources` use pinned-oracle goldens; `tilemap-physics-nav` and the diagnostics
  cases are explicitly marked Bloodot-runtime goldens because pinned Godot TileMapLayer
  physics/navigation updates are deferred across internal update frames.

## Scenario schema v1

A scenario is a JSON object with integer `schema` (`1`), non-empty string `name`, and array
`steps`. Each step is an object with a string `action`. Unknown actions are rejected with
`scenario.action_unknown`; any other schema version is rejected with
`scenario.schema_unsupported`. An optional top-level string `expect_startup_diagnostic` declares
that project/autoload/main-scene startup must fail with that normalized diagnostic code before any
step runs: Bloodot emits `run_started`, `diagnostic` with the expected code, and `run_finished`
with zero frames instead of executing steps or exposing nodes. A different diagnostic or a
successful startup fails `scenario.startup_expected`; conformance verification also checks that
the fixture tree is byte-for-byte unchanged.

| Action | Fields | Behavior |
| --- | --- | --- |
| `load_scene` | `scene` (`res://...`) | Loads a composed text or binary scene, attaches stored connections, emits enter/ready lifecycle signals for the subtree, emits `node_added` for each node in the new tree, and starts it |
| `load_main_scene` | none | Loads the effective main scene (project setting or `--scene` override) with the same stored-connection/lifecycle/node_added ordering as `load_scene`; missing selection fails with `project.main_scene_missing` |
| `load_resource` | `path` (`res://...`), optional `into` | Loads a supported `.tres`/`.tscn`/`.res`/`.scn` resource or `.wav`/`.flac` audio source through the transactional loader, stores an object handle, with no trace event |
| `check_script` | `path` (`res://...`) | Compiles/analyzes a standalone `.gd` script through the same loader/cache, emits `script_checked` with the normalized path, and fails transactionally on parse/analyze/compile/load/warning-as-error/limit diagnostics; no instance is created and no output is stored |
| `load_script` | `path` (`res://...`), optional `into` | Compiles/loads a `.gd` file as a `GDScript`/`Script` resource, emits `script_loaded` with the normalized path, and stores the object handle when `into` is present |
| `run_script` | `path` (`res://...`), optional `method` (default `_ready`), optional `into` | Compiles/instantiates a standalone script on its declared base (a supported node base or `RefCounted`), emits `script_loaded`, calls `method` with no arguments, stores any result when `into` is present, and emits `script_output`/`script_diagnostic`/`script_backtrace` as the script runs; missing functions fail `script.function_missing` and unsupported bases `script.base_unsupported` |
| `weakref` | `from` or `from_var`, optional `into` | Creates a `WeakRef` targeting an object value, with no trace event; non-object input fails with `scenario.argument_invalid` |
| `is_instance_valid` | `from`/`from_var` or `value`/`value_var`, optional `into` | Stores whether an object handle is still valid (false for non-objects), with no trace event |
| `class_exists` | `class`, optional `into` | Queries the generated `ClassDB` descriptors and stores a `bool`, with no trace event |
| `class_parent` | `class`, optional `into` | Stores the direct parent class as a `StringName` (empty for `Object`), with no trace event; unknown classes fail with `scenario.class_unsupported` |
| `class_property_default` | `class`, `property`, optional `into` | Stores the generated ClassDB property default (`null` when absent), with no trace event; unknown classes fail with `scenario.class_unsupported` |
| `callable` | `target_var`, `method`, optional `into` | Creates a `Callable` bound to an object variable and method `StringName`, with no trace event; non-object targets fail with `scenario.argument_invalid` |
| `probe` | `parent`, `name`, optional `label`, optional `into`, optional `process`/`physics_process` bools (default `true`), optional `process_mode`/`process_priority`/`physics_priority` ints | Creates an instrumented child Node and emits `probe` events for `parented`, `enter_tree`, `post_enter_tree`, `ready`, `exit_tree`, `process`, `physics_process`, `unparented`, and `predelete` in Godot order |
| `watch_signal` | `target` or `target_var`, `signal`, `name` | Connects an internal trace recorder to a signal; each emission emits `signal_emitted` with `name` as its label and satisfies `wait_signal` for that label; missing targets/signals fail with `scenario.target_not_found`/`scenario.argument_invalid` |
| `project_setting` | `key`, optional `into` | Looks up a full `project.godot` setting with built-in defaults and stores the Godot `Variant`; unknown keys return the null default |
| `resolve_path` | `path` (`res://...` or `user://...`), optional `into` | Stores the trace-safe resolved path token (`<project>/...`, `<data>/<engine>/...`, `<data>/...`); invalid or unsupported paths fail with `path.invalid`/`path.unsupported` |
| `advance_frames` | `count` (non-negative integer) | Per frame: emits `frame_started`; idle phase emits `process_frame`, flushes deferred calls, runs active `Timer` callbacks and processing probes in priority order with delta `1 / fixed_fps`, flushes deferred calls, flushes pending frees; physics phase emits `physics_frame`, runs active physics `Timer` callbacks and probes in priority order, flushes deferred calls and pending frees; emits `frame_finished`; advances the tree frame count |
| `get_property` | `target` or `target_var`, `property`, optional `into` | Reads a property, emits `property_read`, optionally stores the value |
| `set_property` | `target` or `target_var`, `property`, `value` or `value_var` | Writes a property, emits `property_written` |
| `call` | `target` or `target_var`, `method`, optional `args`, optional `into` | Calls a supported method, emits `method_called`, optionally stores the result |
| `alias` | `from`, `into` | Copies a variable handle; aliased containers share storage, with no trace event |
| `set_var` | `name`, `value` or `value_var` | Stores a literal or variable value locally, with no trace event |
| `snapshot` | `name`, `from_var` or `target` | Emits `snapshot` with the normalized value or node reference |
| `particle_sample` | `label`, `target` or `target_var` (a `CPUParticles2D`/`GPUParticles2D`/`CPUParticles3D`/`GPUParticles3D` node), optional `limit` (integer `1..512`, default `16`) | Emits `particle_sample` with the resolved node path, class, `amount`, active count, `emitted_total`, `cycle`, simulated `time`, and up to `limit` active particles in deterministic draw order (`slot`, `age`, `lifetime`, `position`, `velocity`, `angle`, `scale`, `color`; 3D entries use three components) without mutating simulation state |
| `expect_diagnostic` | `code` | Must immediately follow a failing step; matching code emits `diagnostic` and succeeds |
| `wait_signal` | `signal` (a `watch_signal` `name` label) | Advances whole frames until the watched signal emits that label again; an unwatched label fails with `scenario.argument_invalid` |
| `wait_timer` | `seconds` (non-negative finite number) | Advances whole frames at the injected `fixed_fps` until at least `seconds` have elapsed; zero advances no frames |
| `read_text` | `path` (`res://...`), optional `into` | Reads a project text file into a Godot String; missing files fail with `scenario.file_missing` |
| `instantiate` | `class`, optional `into` | Creates a public object handle; supports `"ConfigFile"`, `"Gradient"`, `"Resource"`, `"TileSet"`, `"TileSetAtlasSource"`, `"PackedScene"`, `"ViewportTexture"`, `"WeakRef"`, `"Animation"`, `"AnimationLibrary"`, `"AnimationNode*"`/`"AnimationNodeStateMachineTransition"`/`"AnimationNodeStateMachinePlayback"` animation-tree resources, `"AudioServer"`, `"AudioBusLayout"`, the `"Input"`/`"InputMap"` singletons, audio stream resource classes, particle classes (`"CPUParticles2D"`, `"GPUParticles2D"`, `"CPUParticles3D"`, `"GPUParticles3D"`, `"ParticleProcessMaterial"`, `"GradientTexture1D"`), and detached node classes (`"Node"`, `"Node2D"`, `"Sprite2D"`, `"Camera2D"`, `"CanvasLayer"`, `"SubViewport"`, `"Timer"`, `"AudioStreamPlayer"`, `"TileMapLayer"`, `"AnimationPlayer"`); other classes fail with `scenario.class_unsupported` |
| `parse_variant` | `text` or `text_var`, optional `into` | Parses Godot text Variant syntax; malformed text fails with `variant.malformed` |
| `compare` | `left`/`left_var`, `right`/`right_var`, `op`, optional `into` | Compares Godot values with `eq`/`ne`/`lt`/`le`/`gt`/`ge`; incompatible operands fail with `scenario.argument_invalid` |
| `convert` | `value` or `value_var`, `to`, optional `into` | Converts through Godot Variant conversion rules; unknown or unsupported targets fail with `variant.type_unsupported` |
| `capture_frame` | `name` (safe file stem), optional `target` (`/root`, a scene-root-relative node name/path, or an absolute `/root/...` path), or optional `target_var` (scenario variable holding a root `Window` or `SubViewport` object) | Renders the selected viewport (root or `SubViewport` render target) and emits `frame_captured` with the resolved target path, actual render-target `width` and `height`, `name`, `frame`, `format: "png"`, and `pixel_format: "rgba8"`; with `--capture-dir`, writes a canonical PNG sidecar `<name>.png` atomically after success. Missing paths/non-Viewport targets fail `capture.target_unsupported`; freed/non-Viewport object targets fail `capture.target_invalid` |
| `capture_audio` | `name` (safe file stem) | Emits `audio_captured` with `name`, `frame`, `sample_rate`, `channels: 2`, `sample_count`, and `format: "wav_pcm_s32le"` (no sample payload); with `--capture-dir`, writes the cumulative stereo 32-bit PCM WAV prefix `<name>.wav` atomically after success |
| `inject_input` | `kind` plus kind fields (see Input contract) | Queues one deterministic input event in the same host queue as window events; events are applied in order at the input point at the start of the next advanced frame, with no trace event until applied |

Value conventions:

- `target` is a node path such as `/root/Main`; `target_var` names a scenario variable holding a
  value. `capture_frame` also accepts a viewport name/path relative to the scene root (for
  example `View` or `NestedParent/NestedChild`) or a `target_var` holding a viewport node.
  `args` elements and `value` fields may be inline JSON literals or variable references of
  the form `{"$$var":"name"}`; `*_var` fields are the equivalent named form.
- Scenario locals hold Godot values only; JSON literals become Godot `Variant` values (JSON
  arrays and dictionaries become untyped Godot containers, and integers and floats stay
  distinct). Blood's own strings and containers are never exposed as scenario values.
- `resolve_path` snapshots are plain strings with host roots normalized: `res://` paths render
  under `<project>/...`; default `user://` paths render under
  `<data>/<engine>/app_userdata/...` with the engine segment normalized, and custom user
  directories render under `<data>/<custom>/...`.
- Assignment, aliasing, and returned containers share storage in the explicit `ValueStore`;
  `duplicate()` allocates independent storage. Typed containers validate writes through Godot
  strict conversion and reject incompatible writes with `container.type_mismatch`; invalid
  indices fail with `container.index_out_of_range`.
- Input contract: windowed hosts queue key press/release, mouse button press/release, mouse
  motion, focus changes, resize/move, and close/quit events; the live host decodes key/mouse
  window events and ignores unsupported device/event families (gamepad, touch, tablet, IME
  text, scroll wheel and other unknown window events are not queued; pointer button mapping is
  left/right/middle to Godot buttons `1`/`2`/`3`). Input `x`/`y` coordinates are window-space
  pixels; the root window maps them through the active viewport/stretch transform
  (`content = (window - letterbox_margin) / window_scale`, matching `Window.get_mouse_position`)
  and trace records both `window_position` and mapped `position`; mouse motion also records raw
  `relative` and transformed `viewport_relative`. Queued events are applied in FIFO order at a
  deterministic input point at the very start of each advanced frame, before `frame_started` and
  process/physics callbacks; events are not visible before a frame starts. Applied events emit
  normalized `input_event` trace lines with `kind` `"key"` (`frame`, `pressed`, `keycode`,
  `physical_keycode`, `key_label`, `echo`, `modifiers`), `"mouse_button"` (`pressed`, `button`,
  `double_click`, `modifiers`, `window_position`, `position`), `"mouse_motion"` (`modifiers`,
  `window_position`, `position`, `relative`, `viewport_relative`), or `"focus"` (`focused`).
  Focus loss releases pressed keys and pressed actions and clears just-state like Godot; focus
  gain does not restore keys. `Input` supports `is_key_pressed`, `is_physical_key_pressed`,
  `is_key_label_pressed`, `is_mouse_button_pressed`, `is_action_pressed` (with optional exact
  modifier match), `is_action_just_pressed`, `is_action_just_released`,
  `get_action_strength` (deadzone-adjusted), `get_action_raw_strength`, `get_axis`,
  `get_vector` (circular deadzone and normalization), `get_mouse_button_mask`,
  `get_last_mouse_velocity`, `get_last_mouse_screen_velocity`, `is_anything_pressed`,
  `action_press`, and `action_release`; `InputMap` supports `has_action`,
  `action_get_deadzone`, and `action_set_deadzone`. Just-pressed/just-released states are
  frame-stamped and clear at the next frame boundary (same-frame `action_press`/`action_release`
  report true immediately and false after the next frame; queued host/injected events report
  false when queried after their frame has advanced). Modifier matching uses Godot's subset rule
  on press and equality for exact queries; bindings match device, keycode/physical/label and
  location, and mouse button index. Mouse position is queried through the root `Window`'s
  `get_mouse_position` (the `Input` singleton has no `get_mouse_position` method in Godot's
  ClassDB; detached windows report `(0, 0)`). Mouse velocity tracking is deterministic in the
  fixed-frame runtime: it uses the logical clock `frames * 1/fixed_fps`, resets on the first
  motion, and accumulates until at least `0.1` seconds have elapsed (capped at `3` seconds);
  oracle-compared goldens therefore avoid wall-clock velocity assertions and deterministic
  velocity behavior is covered by offline tests. `inject_input` payloads use `kind` `"key"`
  (`pressed`, optional `keycode`/`physical_keycode`/`key_label`/`location`/`device`/`echo`/
  `unicode` and modifier booleans `shift`/`ctrl`/`alt`/`meta`; at least one non-zero key
  identifier is required), `"mouse_button"` (`pressed`, `button` `1..9`, `x`, `y`, optional
  `double_click`/`device`/modifiers), `"mouse_motion"` (`x`, `y`, optional
  `relative_x`/`relative_y`/`device`/modifiers), or `"focus"` (`focused`). Missing or
  wrong-typed fields report `scenario.malformed`; unknown kinds or out-of-range/invalid values
  report `scenario.argument_invalid`. Input/InputMap methods and properties outside the listed
  surface fail `scenario.method_unsupported`/`scenario.property_unsupported` (for example
  `Input.parse_input_event` and `InputMap.action_add_event`); other
  unsupported host/device events are ignored without diagnostics. `Input.mouse_mode` is a
  supported reflected property with deterministic state for the Godot MouseMode values
  (`0` VISIBLE, `1` HIDDEN, `2` CAPTURED, `3` CONFINED, `4` CONFINED_HIDDEN; `5` MAX is rejected
  as a value); the pinned `ui` package exposes only cursor shapes and no hide/confine API, so a
  live windowed run records the requested mode in `InputState` without changing the OS cursor.
- Stage 4 UI input, focus, and hover: injected mouse and keyboard events run through Godot's
  `_input` → GUI → shortcut/unhandled order without duplicate delivery; mouse motion updates
  hover hierarchies and emits `mouse_entered`/`mouse_exited` plus enter/exit notifications,
  left click focuses the first hovered focusable Control and bubbles `gui_input` through
  Control ancestors with local event positions, and `accept_event()` stops further bubbling,
  `_input`, and unhandled phases. Control exposes `focus_mode`, `mouse_filter`,
  `focus_neighbor_left/top/right/bottom`, `focus_next/previous`, and
  `accept_event`/`has_focus`/`grab_focus`/`release_focus`/`find_next_valid_focus`/
  `find_prev_valid_focus`/focus-mode/mouse-filter/focus-path methods; Tab/Shift+Tab traversal
  and directional arrows follow visible focusable controls, explicit paths, wrap-around, and
  release focus when a focused Control is hidden or disabled. `BaseButton` supports hover,
  press/release, keyboard `ui_accept`, `action_mode` press/release, toggle mode, disabled
  buttons, `_pressed`/`_toggled` callbacks, and `pressed`/`toggled`/`button_down`/`button_up`
  signals; `LineEdit` supports focus editing, click caret placement, unicode insertion
  (respecting `max_length` and `text_change_rejected`), backspace/delete, caret movement,
  submit/cancel, `text_changed`/`text_submitted`/`editing_toggled` signals, and
  `edit`/`unedit`/`is_editing`. Viewport exposes `gui_get_focus_owner`,
  `gui_get_hovered_control`, and `gui_release_focus`; scenarios can snapshot focus and hover
  through the additive `ui_state` trace event. The oracle-derived `ui-input` golden covers
  hover, focus, press/release, toggles, disabled/hidden controls, `accept_event`, text editing,
  focus traversal, and hidden-control cleanup; the Bloodot-only `ui-input-diagnostics` golden
  covers invalid property/method values and unsupported Control/BaseButton/LineEdit features.
  Drag-and-drop, context menus, IME/virtual keyboards, selection/clipboard operations, button
  groups, and joystick/touch focus navigation remain unsupported and report stable diagnostics.
- Supported node properties: `name` (read returns `StringName`; writes require a non-empty
  `String` and rename the node and update paths), `unique_name_in_owner`, `scene_file_path`,
  `owner` (read returns the owner node or null), `process_mode` (0 inherit, 1 pausable, 2 when
  paused, 3 always, 4 disabled), `process_priority`, `process_physics_priority`, and
  `metadata/<key>` (read returns the value or null; writes retain the new value and release the
  old one).
- Supported node methods: `get_path` (returns `NodePath`), `get_name` (returns `StringName`),
  `get_class` (returns `String`), `get_scene_file_path`, `get_node`, `get_node_or_null`,
  `has_node` (`.`/`..` and `%Unique` paths), `get_parent`, `get_owner`, `set_owner`,
  `get_child_count`, `get_child`, `get_children` (typed `Array[Node]`), `get_index`, `get_groups`
  (typed `Array[StringName]`), `is_in_group`, `add_to_group`, `remove_from_group`,
  `add_child(child[, force_readable_name])`, `remove_child(child)`, `reparent(new_parent[,
  keep_global_transform])`, `get_tree`, `is_inside_tree`, `is_node_ready`, `can_process`,
  `set_process`/`is_processing`, `set_physics_process`/`is_physics_processing`,
  `set_process_mode`/`get_process_mode`, `set_process_priority`/`get_process_priority`,
  `set_physics_process_priority`/`get_physics_process_priority`, `get_meta(key)`,
  `set_meta(key, value)`, `has_meta(key)`, `get_meta_list` (returns a typed `Array[StringName]`),
  `queue_free`, and `is_queued_for_deletion`. Node signal methods come from `Object`:
  `add_user_signal`, `remove_user_signal`, `has_signal`, `has_user_signal`, `connect`,
  `disconnect`, `is_connected`, `has_connections`, `emit_signal`, and `call_deferred`. Node
  built-in signals `tree_entered`, `ready`, `tree_exiting`, `tree_exited`,
  `child_entered_tree`, `child_exiting_tree`, `child_order_changed`, and `renamed` emit in
  Godot's enter/ready/exit/unparent/rename order, including detached children and stored `.tscn`
  connections.
- `CanvasItem`/`Node2D` transform and state properties round-trip through reflection and
  snapshots without drawing: `visible`, `modulate`, `self_modulate`, `show_behind_parent`,
  `top_level`, `clip_children`, `oversampling_with_scale`, `light_mask`, `visibility_layer`,
  `z_index`, `z_as_relative`, `y_sort_enabled`, `texture_filter`, `texture_repeat`,
  `use_parent_material`, plus `position`, `rotation`, `rotation_degrees`, `scale`, `skew`, and
  the derived `global_position`, `global_rotation`, `global_rotation_degrees`, `global_scale`,
  and `global_skew`. Transform math follows Godot's f32 `Transform2D` operations (including
  affine inverse, scale/skew extraction, length normalization, rotation/scale/skew setters,
  near-zero scale clamping to `CMP_EPSILON`, and f32 trig rounded from accurate f64 kernels);
  `top_level` bypasses the parent transform; `global_*` setters convert through the parent's
  inverse transform. Visibility follows Godot's `CanvasItem`: `is_visible_in_tree` walks the
  immediate CanvasItem parent chain, setter/method changes emit `visibility_changed` and, when
  hiding a previously visible node, `hidden`, and propagate to direct CanvasItem children;
  entering the tree emits `visibility_changed` for visible-in-tree nodes before `tree_entered`.
  Ordering properties do not change tree child order; they drive CanvasItem rendering order.
  Canonical root viewport rendering composes visible CanvasItems like Godot: `modulate` stacks
  multiplicatively through canvas ancestors (with `self_modulate` applied only to the item's own
  draw), subtrees with effective modulate alpha below `0.007` are skipped, `show_behind_parent`
  draws the child before its parent, `top_level` breaks parent transform/modulate/z/filter/
  repeat inheritance (visibility propagation still follows the parent CanvasItem), `z_index`
  honors `z_as_relative` and z-bucket insertion order, `y_sort_enabled` sorts direct canvas
  children by relative y (flattening nested y-sorted children), and `clip_children` modes
  `1` (clip only) and `2` (clip and draw) composite the clipped subtree through the owner's
  alpha mask. `texture_filter` and `texture_repeat` inherit from the item through its canvas
  parent to the root viewport's project-derived defaults; transform/vertex snapping rounds
  origins, Sprite2D destination offsets, transforms, and quad corners to pixels, and the
  software renderer supports nearest/linear filtering with disabled/clamped, repeat, and
  mirror wrapping; mipmap/anisotropic `texture_filter` enum values are accepted as property
  values but collapse to nearest/linear sampling (mipmap/anisotropic GPU filtering is not
  claimed). `clip_children` nested on a descendant is composed recursively through
  clip-group layers. Unsupported drawing/material/shader/lighting members (for example
  `material`, `shader_parameter/*`, `queue_redraw`, and `draw_rect`) remain explicit
  `scenario.property_unsupported`/`scenario.method_unsupported` failures.
- Supported `CanvasItem`/`Node2D` methods: `show`, `hide`, `set_visible`, `is_visible`,
  `is_visible_in_tree`, `set_modulate`/`get_modulate`, `set_self_modulate`/`get_self_modulate`,
  `set_draw_behind_parent`/`is_draw_behind_parent_enabled`,
  `set_as_top_level`/`is_set_as_top_level`, `set_clip_children_mode`/`get_clip_children_mode`,
  `set_oversampling_with_scale`/`get_oversampling_with_scale`, `set_light_mask`/`get_light_mask`,
  `set_visibility_layer`/`get_visibility_layer`, `get_visibility_layer_bit`/
  `set_visibility_layer_bit`, `set_z_index`/`get_z_index`, `set_z_as_relative`/`is_z_relative`,
  `set_y_sort_enabled`/`is_y_sort_enabled`, `set_texture_filter`/`get_texture_filter`,
  `set_texture_repeat`/`get_texture_repeat`, `set_use_parent_material`/
  `get_use_parent_material`, and `Node2D` `get_position`/`set_position`,
  `get_rotation`/`set_rotation`, `get_rotation_degrees`/`set_rotation_degrees`,
  `get_scale`/`set_scale`, `get_skew`/`set_skew`, all five `get_global_*`/`set_global_*`
  pairs, `translate`, `global_translate`, `rotate`, `apply_scale`, `move_local_x`,
  `move_local_y`, `to_local`, and `to_global`.
- `Viewport`/`SubViewport` and `ViewportTexture`: supported scene node classes include
  `SubViewport` (parent `Viewport`, inherits `Node`) and supported resource classes include
  `ViewportTexture` (parent `Texture2D`). `NodePath`-typed properties are supported through
  `SurfacePropertyKind.NodePath` scene/reflection checks and conversion. `Viewport` exposes
  `transparent_bg`, `get_texture`, `has_transparent_background`, and
  `set_transparent_background`; `SubViewport` additionally exposes `size` and
  `render_target_update_mode` (and `get_size`/`set_size`, `get_update_mode`/`set_update_mode`);
  `ViewportTexture` exposes `viewport_path` and `get_viewport_path_in_scene`/
  `set_viewport_path_in_scene`. Other `Viewport`/`SubViewport` members such as
  `render_target_clear_mode`, `size_2d_override`, `view_count`, `get_clear_mode`, and
  `get_world_2d` remain explicit `property_unsupported`/`method_unsupported` failures.
- `Viewport`/`SubViewport` render targets are independent offscreen viewports. Each in-tree
  `SubViewport` owns a canonical RGBA8 render target sized by `size` (default `512x512`,
  positive dimensions within the frame pixel cap), cleared each rendered frame with the
  project's `default_clear_color` (or transparent black when `transparent_bg` is true), and
  composed from its own descendant `CanvasItem`/`CanvasLayer` tree and 3D subtree with its own
  active `Camera2D`/`Camera3D` selection and viewport dimensions (3D projection uses the target
  width/height aspect); 2D/UI children render over the target's 3D content. Root rendering also
  renders its own root 3D subtree with the root active `Camera3D` and skips `SubViewport`
  subtrees. Deterministic viewport limits require each `SubViewport` size to be positive,
  at most `16384` per axis, and at most `32,000,000` pixels, with at most `32` SubViewports and
  `64,000,000` total SubViewport pixels; malformed loaded sizes/update modes report
  `scene.property_invalid` and count/pixel budget violations report `viewport.limit_exceeded`.
  `render_target_update_mode` supports `0` disabled (retain last frame), `1` once (render the
  next frame then stay unchanged until `set_update_mode(1)`/property write re-arms it), `2`
  when-visible (no automatic render without a supported container), `3` when-parent-visible
  (render), and `4` always (render every frame); out-of-range values fail
  `scenario.argument_invalid`. Resizing a target immediately allocates a fresh initial frame at
  the new size and syncs bound textures. `ViewportTexture` resources resolve `viewport_path`
  relative to the scene root (or absolute `/root/...`), bind to the target's frame, and are
  re-synced on every target render/resize; `SubViewport.get_texture()` returns a
  `ViewportTexture` bound directly to that node. A `SubViewport` target renders before any
  viewport whose `Sprite2D` displays its texture (and before the root viewport), supporting
  sibling cross-display and nested parent/child composition; unresolved paths, non-Viewport
  targets, and dependency cycles fail explicitly (`scene.reference_invalid`,
  `viewport.composition_cycle`) instead of drawing partial content. Freeing a `SubViewport`
  invalidates its render target and bound textures (width/height become zero); capturing a freed
  object target fails `capture.target_invalid`, and capturing a missing path fails
  `capture.target_unsupported`.
- `Camera2D` emits and reflects `enabled`, `zoom`, `offset`, `anchor_mode` (`0` fixed top-left,
  `1` drag center), and `ignore_rotation`, plus matching getters/setters and
  `make_current`/`is_current`. Entering the tree makes the first enabled camera current when the
  viewport has no camera; `make_current` applies only to enabled in-tree cameras; disabling,
  removing, or clearing the current camera assigns the next enabled camera in tree order, and
  non-enabled cameras do not affect framing. Camera framing matches Godot's `get_camera_transform`:
  screen size is the root viewport's visible content rect, zoom is reciprocal, drag-center adds
  the rotated half-screen offset in zoomed coordinates, anchor mode top-left omits it, camera
  offset combines in world space, and `ignore_rotation` suppresses the camera rotation.
- `CanvasLayer` exposes/reflects `layer`, `visible`, `offset`, `rotation`, `scale`, `transform`,
  `follow_viewport_enabled`, `follow_viewport_scale`, and matching getter/setter plus
  `show`/`hide`/`get_final_transform` methods and `visibility_changed`. Layers render in ascending
  `layer` order, then sibling index, around the root canvas (`layer 0`), with hidden layers and
  their CanvasItem subtrees omitted; visibility changes propagate to direct CanvasItem children
  and emit `visibility_changed`. `offset`/`rotation`/`scale` update the layer transform like
  Godot (`set_rotation_and_scale` plus origin), `transform` preserves all three views, and
  viewport-following layers compose the active camera canvas transform with the follow scale and
  layer transform, pivot-scaling around the root render target's center in rendering and
  reporting the same final transform from `get_final_transform`. Unsupported members such as
  `custom_viewport` or `get_canvas` fail explicitly.
- Root stretch framing supports `disabled`, `canvas_items`, and `viewport` modes with `ignore`,
  `keep`, `keep_width`, `keep_height`, and `expand` aspects and a positive scale factor. Framing
  computes Godot's screen size, viewport size override, final render size, content scale, and
  stretch transform (including floor/clamp-to-2 behavior and transparent background), and applies
  consistently to software rendering, canvas capture pixels, and trace capture dimensions.
  Resizing the root `Window` (via `size` or `set_size`) recomputes the session framing and root
  viewport immediately so captures under all modes/aspects track the new dimensions, and repeated
  runs stay byte-identical.
- `Sprite2D` matches Godot's frame/region geometry and rendering: properties `texture`,
  `centered`, `offset`, `flip_h`, `flip_v`, `hframes`, `vframes`, `frame`, `frame_coords`,
  `region_enabled`, `region_rect`, and `region_filter_clip_enabled` round-trip through
  reflection; methods cover the matching getters/setters plus `get_rect` and `is_pixel_opaque`.
  `set_frame` ignores out-of-range frames, `set_frame_coords` bounds-checks, and
  `set_hframes`/`set_vframes` remap or reset the active frame like Godot. Canonical root
  viewport rendering draws visible textured frames/regions as straight-alpha textured quads
  through the inherited `Node2D` transform, using inherited nearest/linear filtering and
  disabled/repeat/mirror wrapping, centered/offset placement (pixel-snapped when the viewport
  transform snap setting is enabled), frame grids, regions (including region UV clamping),
  and flips; missing, cleared, empty, or zero-sized region textures draw nothing without
  partial output.
- `Timer` state and behavior match Godot: properties `wait_time` (default 1.0),
  `autostart`, `one_shot`, `paused`, `process_callback` (`0` physics, `1` idle, default idle),
  `ignore_time_scale`, and read-only `time_left`; methods `start([time_sec])`, `stop`,
  `get_wait_time`/`set_wait_time` (non-positive set values are ignored), `has_autostart`/
  `set_autostart`, `is_one_shot`/`set_one_shot`, `is_paused`/`set_paused`,
  `is_ignoring_time_scale`/`set_ignore_time_scale`, `get_timer_process_callback`/
  `set_timer_process_callback`, `is_stopped`, and `get_time_left` (clamps non-positive values to
  zero). Autostart starts the timer once when the node first becomes ready and consumes the
  autostart flag; `stop` clears autostart and resets `time_left` to `-1`; `start` outside the
  tree is ignored; calling `start` inside the tree resets `time_left` to `wait_time` (using a
  positive argument as the new wait time). Active timers run in their callback phase in process
  priority/preorder order with the injected fixed frame delta, subtract delta, and emit
  `timeout` when `time_left < 0`: repeating timers add `wait_time` and continue, one-shot timers
  stop. Tree pause and per-node process modes are honored through `can_process`; paused timers
  do not advance. `timeout` and visibility signals use the standard signal delivery/connection
  path, including stored `.tscn` connections.
- `TileMapLayer` methods/properties match the supported surface listed under "TileMapLayer and
  tile sets", including `set_cell`/`erase_cell`/`fix_invalid_tiles`/`clear`,
  `get_cell_source_id`/`get_cell_atlas_coords`/`get_cell_alternative_tile`/`get_cell_tile_data`,
  `is_cell_flipped_h`/`is_cell_flipped_v`/`is_cell_transposed`, `get_used_cells`/
  `get_used_cells_by_id`, `map_to_local`/`local_to_map`, `get_surrounding_cells`/
  `get_neighbor_cell`, `set/get_tile_map_data_from_array`/`get_tile_map_data_as_array`,
  per-property getter/setters, `update_internals`, `notify_runtime_tile_data_update`, and
  `get/set_navigation_map`. TileSet/TileSetSource/TileSetAtlasSource/TileData methods and
  properties mirror the pinned ClassDB surface covered in `metadata/supported_surface.json`.
- `AnimationTree` supports `AnimationNodeAnimation`, `AnimationNodeBlendTree`,
  `AnimationNodeOutput`, `AnimationNodeBlend2`/`Blend3`, `AnimationNodeAdd2`/`Add3`,
  `AnimationNodeSub2`, `AnimationNodeTimeScale`, `AnimationNodeTimeSeek`,
  `AnimationNodeOneShot`, `AnimationNodeTransition`, nested/blend-tree `AnimationNodeStateMachine`
  root and nested state machines, and `AnimationNodeStateMachineTransition` resources with
  deterministic limits (`ANIMATION_TREE_MAX_NODES=64`, `MAX_DEPTH=16`, `MAX_STATES=64`,
  `MAX_TRANSITIONS=128`, `MAX_INPUTS=16`, `MAX_EVALUATION_STEPS=1024`). Parameters are exposed as
  `parameters/...` paths with per-node `current_length`/`current_position`/`current_delta`,
  `blend_amount`, `add_amount`, `sub_amount`, `scale`, `seek_request`, one-shot request/fade
  values, transition request/current/previous indices and xfade state, state-machine playback
  object, and `conditions/<name>` booleans; read-only parameters reject writes. Evaluation shares
  the fixed-frame scene-tree clock and `AnimationPlayer` sampling semantics for value tracks and
  position/rotation/scale 3D tracks, emits deferred `animation_started`/`animation_finished`
  node signals and state-machine playback `state_started`/`state_finished` signals, dispatches
  method-track callbacks, and validates graphs transactionally before reporting
  `animation.tree_node_unsupported`, `animation.tree_graph_invalid`,
  `animation.tree_parameter_invalid`, `animation.tree_unsupported`, or
  `animation.tree_limit_exceeded`. Resource properties/methods dispatch through the same
  binding/native/script path as other `Resource` classes; `set_animation_player` links an
  `AnimationPlayer`'s root and libraries and emits `animation_player_changed`.
  **Partial/divergences (Bloodot-only, not oracle-derived):** grouped state machines
  (`state_machine_type == 2`), node filters (`filter_enabled == true`), non-empty
  `advance_expression`, non-zero one-shot `autorestart_random_delay`, and non-numeric value-track
  types are rejected with stable diagnostics rather than evaluated; state-machine travel uses a
  deterministic A* cost approximation and transitions do not implement grouped sub-machines;
  transition `auto_advance`/blend exactness and one-shot autorestart/fade edge cases are
  simplified; quaternion blending uses normalized slerp accumulation and custom timeline scaling
  is simplified; `AnimationNodeBlendTree`/`AnimationNodeStateMachine` `node_changed` and
  animation-node rename/remove signals and node-filter APIs are unclaimed; returned
  `StringName[]` values trace as plain arrays rather than oracle `typed_array` wrappers.
  Oracle/state-machine conformance coverage for these simplifications is intentionally marked
  `bloodot-runtime` in `conformance/goldens/stage4-animation-tree*.json` with fixtures under
  `fixtures/stage4-animation-tree*`. The pinned oracle driver supports the AnimationTree fixture
  classes, properties, and methods and executes the scenario; the checked-in goldens remain
  Bloodot-runtime provenance because of the documented trace normalization/edge semantics.
- `Animation`, `AnimationLibrary`, and `AnimationPlayer` support value, position/rotation/scale
  3D, blend-shape, and method tracks with nearest, linear, cubic (smoothstep), linear-angle, and
  cubic-angle interpolation, transition curves, discrete update mode, markers, lengths, loop
  modes (`none`, `linear`, `ping_pong`), seeking, speed scale, pause/resume, reverse,
  queue/next/blend settings, autoplay, and dynamic libraries. Track paths resolve relative to the
  player's `root_node` (default `..`); value tracks apply in track order and method tracks dispatch
  through the shared binding/script path with deferred or immediate callbacks, freed-target
  safety, and `animation_started`/`animation_finished`/`current_animation_changed`/
  `animation_libraries_updated`/`animation_list_changed`/`caches_cleared` signals. Unsupported
  track types, interpolation/update modes, malformed keys/libraries, and length/key/marker/
  library limits fail with stable `animation.*` diagnostics without partial playback state.
- Node add/remove/reparent/free ordering follows Godot: adding enters the subtree forward,
  emits `tree_entered`/`node_added`/`child_entered_tree`, propagates ready only on first ready
  (post-enter notifications and `ready` signal), then `tree_changed` and parent
  `child_order_changed`; removing emits reverse `exit_tree`, `tree_exiting`, `node_removed`,
  parent `child_exiting_tree`, unparent, `tree_changed`, `child_order_changed`, then reverse
  `tree_exited`; freeing emits `predelete` before unparenting (and for detached children emits
  `unparented` plus parent `child_order_changed`). Detached node handles stay valid and bound to
  stable node ids: `get_path` returns an empty `NodePath`, `get_index` returns `-1`,
  `get_tree`/`get_parent` return null, `is_inside_tree` is false, and `is_node_ready` keeps its
  last state. Duplicate child names auto-rename with `@<Class>@<N>`. Invalid adds/removes/
  reparents fail with `scenario.tree_invalid` without mutating the tree; wrong argument types
  fail with `scenario.argument_invalid`.
- `SceneTree` handles come from `Node.get_tree()` while inside the tree (otherwise null): the
  `paused` property and `set_pause`/`is_paused` methods control pause, `get_frame` returns the
  current 1-based frame, `get_node_count` counts in-tree nodes plus the virtual root Window,
  `get_root` returns the root `Window` (normalized as `{"object":"Window"}`), and
  `process_frame`/`physics_frame` signals emit at the start of the idle and physics phases in
  oracle order. Reading or writing the root `Window` `size` (or calling `set_size`) resizes the
  active session and refreshes root viewport framing/capture dimensions under stretch settings.
  Process priority sorts ascending with ties broken by tree pre-order; process modes resolve
  recursively with inherited root nodes defaulting to pausable, and `can_process` is false
  outside the tree.
- Inherited `Object` reflection is also available on node targets: `is_class`, `has_method`,
  `get`/`set` for the node properties, `call`, `callv`, and `free`; in-tree node values render as
  `{"ref":"/root/..."}` and handles stay bound across renames, detaches, and reparents (detached
  nodes render as `{"object":"Node"}`). Freed node handles become tombstones: `is_instance_valid`
  is false, `WeakRef.get_ref` returns null, and callables targeting them are invalid.
- Supported resource properties: `resource_local_to_scene`, `resource_path`, `resource_name`,
  `resource_scene_unique_id`, `metadata/<key>`, `ViewportTexture.viewport_path`, and for
  `Gradient` `offsets`, `colors`,
  `interpolation_mode`, and `interpolation_color_space`; loading validates resource property
  types, while reflection writes convert with Godot-style rules. Supported object/resource
  methods: `Object.get_class`, `is_class`, `has_method`, `get`, `set`, `call`, `callv`,
  `call_deferred`, `get_meta`, `set_meta`, `has_meta`, `get_meta_list`, `get_reference_count`,
  `reference`, `init_ref`, `unreference`, `free`, `is_queued_for_deletion`, `add_user_signal`,
  `remove_user_signal`, `has_signal`, `has_user_signal`, `connect`, `disconnect`,
  `is_connected`, `has_connections`, and `emit_signal`; `Resource.get_path`, `get_name`,
  `set_path`, `set_name`, `is_built_in`, `is_local_to_scene`, `set_local_to_scene`,
  `get_scene_unique_id`, shallow `duplicate([false])` (deep `true` is unsupported), and
  `emit_changed` (emits the `changed` signal); `ViewportTexture.get_viewport_path_in_scene`,
  `set_viewport_path_in_scene`, and inherited `Texture2D` size/format/image getters;
  `Gradient.get_offsets`, `set_offsets`,
  `get_colors`, `set_colors`, `get_interpolation_mode`, `set_interpolation_mode`,
  `get_interpolation_color_space`, and `set_interpolation_color_space`; `WeakRef.get_ref()`
  returns the target object or null when freed. Signal connections compare callables by base
  object and method, so bound variants match duplicates and disconnects; `CONNECT_DEFERRED` (1),
  `CONNECT_ONE_SHOT` (4), and `CONNECT_REFERENCE_COUNTED` (8) are honored, and signals emit in
  connection order with one-shot entries removed before dispatch. Emitting a signal with no
  signal slot (built-in signal without live connections) returns `2` (`ERR_UNAVAILABLE`).
- `Callable` methods: `call(args...)`, `callv(array)`, `call_deferred(args...)`,
  `get_method()` (returns a `StringName`), `get_object()` (returns the target object or null),
  `is_valid()` (target alive and method known to ClassDB), `bind(args...)`, `bindv(array)`,
  `unbind(count)`, `get_bound_arguments()`, `get_bound_arguments_count()`,
  `get_unbound_arguments_count()`, `is_null()`, `is_custom()`, and `is_standard()`. Binds append
  to the call argument list and unbinds consume raw arguments from the end, matching Godot's
  nested bind/unbind normalization. Unsupported methods fail with
  `scenario.method_unsupported`; unsupported properties/classes fail with
  `scenario.property_unsupported`/`scenario.class_unsupported` rather than silently succeeding.
  `Object.call`/`callv` and `Callable.call`/`callv` enforce the same supported-surface allowlist
  before dispatch. `queue_free` marks a node queued and frees it at the idle-phase delete flush
  (after idle process callbacks, before the physics phase); `free` removes the node subtree
  immediately. Deferred calls and deferred signal connections queued before a frame flush after
  the idle `process_frame` signal and before idle process callbacks; deferred calls queued from
  the `physics_frame` signal or physics callbacks flush after physics process callbacks.
  Deferred calls queued while flushing run in the same flush.
- `ConfigFile` object methods: `parse(text)` (atomic; malformed input fails with
  `config.malformed`), `get_value(section, key[, default])`, `get_sections()`,
  `has_section(section)`, `has_section_key(section, key)`, and `get_section_keys(section)`.
  Sections and keys preserve insertion order, top-level values live in section `""`, and a
  `null` assignment erases the key and removes the section if it becomes empty.
- `String` methods: `length`, `unicode_at`, `char_at`, `substr`, `to_int`, `to_float`,
  `to_utf8_buffer`, `is_empty`, `begins_with`, `ends_with`, `contains`.
- `StringName` methods: `length`, `is_empty`.
- `NodePath` methods: `get_name_count`, `get_name`, `get_subname_count`, `get_subname`,
  `is_absolute`, `is_empty`, `get_concatenated_names`, `get_concatenated_subnames`,
  `get_as_property_path`.
- Container methods: Array `append`, `get`, `set`, `size`, `is_empty`, `duplicate`, `clear`,
  `is_typed`, `is_same_typed`, `get_typed_builtin`, `get_typed_class_name`; Dictionary `get`,
  `has`, `set`, `size`, `is_empty`, `duplicate`, `clear`, typed-metadata and same-type methods;
  every `Packed*Array` supports `size`, `is_empty`, `get`, `set`, `append`, `duplicate`, `clear`,
  plus PackedByteArray `get_string_from_utf8`.
- `expect_diagnostic` requires the immediately previous step to fail with the named code. An
  unexpected failure propagates with its normal exit status and diagnostic and emits no trace;
  an `expect_diagnostic` without a failing predecessor is `scenario.malformed`.

## Trace schema v1

The trace is written to stdout, one JSON object per line, with trailing newlines. Every line
carries `"v":1` and an `"event"` field. Field order is fixed per event. Object references are
normalized to node paths or scenario-local labels: in-tree node snapshots render as
`{"ref":"/root/Main"}`, detached nodes as `{"object":"Node"}`, and method targets render as
`/root/Main` or `$variable`. Raw pointers, allocation addresses, absolute host paths, and
generation counters never appear.

| Event | Fields |
| --- | --- |
| `run_started` | `mode` (`"headless"`) |
| `project_loaded` | `project` (project name, `""` if unset), `main_scene` (effective `res://...` main scene, including a `--scene` override) |
| `script_loaded` | `path` (normalized `res://...` path); emitted for project scripts compiled during startup/autoload/main-scene load and for `load_script`/`run_script` |
| `script_checked` | `path` (normalized `res://...` path); emitted by `check_script` |
| `script_output` | `text` (one captured `print`/`prints`/`printt`/`printraw` output string) |
| `script_diagnostic` | `phase` (`parse`, `analyze`, `compile`, `load`, or `runtime`), `severity` (`error` or `warning`), `code` (stable `script.*` code), `path` (normalized `res://...`), `line`, `column`, `function`, `message` |
| `script_backtrace` | `frames` (array ordered innermost first of `{path, line, column, function}`); emitted with runtime `script_diagnostic` events that capture call frames |
| `node_added` | `path` (`/root/<root node name>` and descendants in preorder), `class` (`"Node"`, `"Node2D"`, `"Sprite2D"`, `"Camera2D"`, `"CanvasLayer"`, `"SubViewport"`, `"Timer"`, `"TileMapLayer"`, or `"AudioStreamPlayer"`) |
| `frame_started` | `frame` (0-based) |
| `frame_finished` | `frame` (same index as its start) |
| `property_read` | `target`, `property`, `value` (normalized value) |
| `property_written` | `target`, `property`, `value` (normalized value) |
| `method_called` | `target`, `method`, `args` (normalized array), `value` (normalized result) |
| `particle_sample` | `label`, `path`, `class`, `amount`, `active`, `emitted_total`, `cycle`, `time`, `particles` (deterministic active-order entries with `slot`, `age`, `lifetime`, `position`, `velocity`, `angle`, `scale`, `color`; 2D entries use two components for position/velocity/scale, 3D entries use three) |
| `snapshot` | `name`, `value` (normalized value or node reference) |
| `signal_emitted` | `name` (label passed to `watch_signal`) |
| `probe` | `frame`, `label`, `phase` (`parented`, `enter_tree`, `post_enter_tree`, `ready`, `exit_tree`, `process`, `physics_process`, `unparented`, `predelete`) |
| `diagnostic` | `code` (expected diagnostic code) |
| `run_finished` | `frames` (number of advanced frames) |

Normalized values are canonical JSON preserving insertion order. Scalars are `null`, booleans,
integers, finite numbers, and escaped JSON strings; non-finite floats render as
`{"float":"inf"}`, `{"float":"-inf"}`, or `{"float":"nan"}`, and finite integral floats in the
safe integer range render as integers. Finite non-integral floats are rendered deterministically
as fixed-point JSON numbers rounded to at most 18 decimal places (ties to even, trailing zeros
trimmed while keeping one fractional digit), matching the oracle's normalized output for f32
and f64 values. Godot-specific values use wrapper objects: `StringName`
as `{"string_name":"..."}`, `NodePath` as `{"node_path":"..."}`, `Transform2D` as
`{"transform2d":[xx,xy,yx,yy,ox,oy]}`, vectors and colors as
`{"vector2":[x,y]}`-style arrays, typed arrays as
`{"typed_array":{"type":"...","value":[...]}}`, typed dictionaries as
`{"typed_dictionary":{"key_type":"...","value_type":"...","entries":[[k,v],...]}}`, dictionaries
with non-string keys as `{"dictionary":[[k,v],...]}`, packed arrays as
`{"packed_byte_array":[...]}` and sibling `packed_*_array` shapes, and objects as
`{"object":"<Class>"}` (for example `ConfigFile`, `Resource`, `Gradient`, `PackedScene`,
`WeakRef`, or the root `Window`), while references to freed objects and tombstones render as
`null`. Untyped arrays
and string-keyed dictionaries use plain JSON arrays and objects in insertion order. `run` emits
one `frame_started`/`frame_finished` pair per `--quit-after` frame and ends with `run_finished`
carrying the advanced frame count; `scenario` emits its step events between `project_loaded` and
`run_finished`. Containers nested beyond the render/parse depth limit render as
`{"trace_depth_limited":true}` (and parsing rejects excessive nesting with `variant.malformed`)
so cyclic or adversarial values cannot overflow the stack. With `--trace <file>` the same trace
is written atomically to `<file>` after success and stdout stays empty; failed runs emit no
success trace.

Fixture output:

```json
{"v":1,"event":"run_started","mode":"headless"}
{"v":1,"event":"project_loaded","project":"Bloodot Hello","main_scene":"res://main.tscn"}
{"v":1,"event":"node_added","path":"/root/Main","class":"Node"}
{"v":1,"event":"frame_started","frame":0}
{"v":1,"event":"frame_finished","frame":0}
{"v":1,"event":"run_finished","frames":1}
```

JSON strings escape quotes, backslashes, and control characters; UTF-8 passes through unchanged.

## Conformance harness and goldens

- `conformance/cases.json` registers each scenario, its fixture project, and its golden path.
- `conformance/upstream_triage.json` is the checked-in triage manifest for the pinned Godot
  GDScript test corpus at commit `b729a56c899680fdc5093270d727c5c8f31479a9`
  (`modules/gdscript/tests/scripts`, MIT). It enumerates every `.gd` corpus file (all 710,
  including `.notest.gd` helpers, completion/LSP fixtures, and deprecated cases) with
  `included`, `adapted`, or `excluded` status, a concrete reason/reason code, owning stage,
  source/output hashes, and upstream commit/version/license attribution; excluded cases are never
  silently dropped. Each entry also records the actual Bloodot attempt (`attempted`, method,
  expected/actual status, matched-upstream flag, outcome, failure kind, and concrete detail).
  `conformance/oracle/generate_upstream_corpus.py` builds a temporary standard Godot project from
  the pinned corpus, attempts all 710 `.gd` files through Bloodot's scenario
  compile/analyze/runtime path (including helpers and editor completion/LSP fixtures), compares
  the 516 upstream test cases with expected `.out` files, records concrete mismatches for every
  remaining case, and derives the fixture subset. The command requires a built Bloodot binary
  (`--bloodot <path>`) and regenerates (`--write`) or checks (`--check`) the manifest and derived
  fixture files.
  The included/adapted subset is 121 cases (114 included verbatim, 7 adapted): the original 82
  cases live in `fixtures/upstream-corpus` and `fixtures/upstream-warnings` across
  `upstream-parser`, `upstream-analyzer-features`, `upstream-analyzer-errors`,
  `upstream-warnings`, and `upstream-runtime`; 39 additional verbatim cases whose upstream `.out`
  matched Bloodot's all-warnings attempt exactly live in `fixtures/upstream-triage` across
  `upstream-triage-parser-errors`, `upstream-triage-parser-features`,
  `upstream-triage-parser-warnings`, `upstream-triage-analyzer-features`,
  `upstream-triage-analyzer-errors`, and `upstream-triage-runtime`. The remaining 589 excluded
  entries are 395 concrete test-case mismatches (diagnostic/code/message/count parity, missing
  output or engine errors, unsupported native/utility/builtin surface, and deprecated
  compatibility), 42 `.notest.gd` helpers, 140 editor completion fixtures, and 12 LSP fixtures,
  each with the actual Bloodot attempt result and a specific owning follow-up instead of a
  category blanket.

  **Known upstream corpus divergences** (589 excluded entries, by owning stage and concrete
  failure kind): Stage 3 parser follow-up (141: 73 compile-ok parse-error mismatches, 47 parser
  message mismatches, 21 parser-vs-analyzer phase mismatches); Stage 5 authoring completion
  (140 editor completion fixtures); Stage 3 analyzer follow-up (136: 75 analyze-error
  compile-ok mismatches, 33 expected failures that compiled, 25 analyzer message/line
  mismatches, 2 inheritance-cycle mismatches, 1 analyzer error-count mismatch); Stage 3 warning
  follow-up (58: 33 warning message mismatches, 23 unexpected warnings, 2 missing warnings);
  `.notest.gd` helpers with no standalone `.out` (42); Stage 3 runtime follow-up (33: 19
  unexpected runtime errors, 6 unsupported scenario actions, 4 output-text mismatches, 4
  Bloodot execution failures); post-Stage 3 native surface (17: 8 unsupported builtin-surface
  members, 6 unsupported native classes/members, 3 unsupported global utilities); Stage 5
  authoring LSP (12 LSP fixtures); Stage 3 compiler follow-up (6 compile-error divergences);
  deprecated compatibility (3); Stage 3 annotation follow-up (1 annotation-validation
  divergence). Parser errors, parser/analyzer features, and runtime outputs are captured
  in-process through Godot's public `Logger`/`OS.add_logger` in `oracle_driver.gd`. Godot's
  template-debug Logger emits analyzer errors as parse-phase `script.parse_error` with column 0,
  normalizes parser annotation errors to `script.parse_error`, and does not emit analyzer
  warnings without the editor debugger, so the analyzer-error/warning and
  `upstream-triage-parser-errors` goldens are explicitly labeled `bloodot-runtime` (with
  per-case runtime-only reasons in the triage manifest and provenance entries) rather than
  claiming oracle parity.
- `conformance/scenarios/walking-skeleton.json` is the Stage 1 scenario: load `res://main.tscn`,
  advance one frame, read `name`, call `get_path` and `get_name`, and snapshot the node and local
  values.
- `fixtures/values` supplies `project.godot`, a minimal `main.tscn`, `containers.cfg`,
  `malformed.cfg`, and `gradient.tres`. The value scenarios are `container-semantics.json`
  (shared Array, Dictionary, and PackedByteArray storage, independent `duplicate()`, typed
  container writes, and Gradient packed copy-on-get/copy-on-set),
  `string-name-path.json` (UTF-32 strings, StringName interning/equality, NodePath segments),
  `numeric-conversions.json` (conversion boundaries, strict numeric acceptance, equality/order),
  `malformed-diagnostics.json` (malformed ConfigFile and text Variant diagnostics), and
  `classdb-reflection.json` (ClassDB existence/parent/default queries, reflection conversions,
  `Object.get`/`set`/`call`/`callv`, `Callable` dispatch, and unsupported-surface diagnostics).
- `fixtures/settings` and `fixtures/settings-custom` cover project setting lookup, built-in
  defaults, safe project-name and custom-user-dir derivation, `<project>`/`<data>` path
  normalization, and main-scene overrides. The scenarios are `project-settings.json`,
  `custom-user-dir.json`, and `scene-override.json` (which records its `scene_override` in the
  golden provenance and runs both engines with the override).
- `fixtures/resources` covers `.tres`/`.tscn` loading, subresources, external resources, header
  and sidecar UIDs, path fallback, relative dependencies, node metadata, property mutation and
  duplication, and resource lifetime. The scenarios are `resources-load.json`,
  `resource-lifetime.json`, `resources-node.json`, and `resource-properties.json`.
- `fixtures/composition` covers nested/instanced text scenes, subresources and overrides, owner
  rules, groups, unique names, `%Unique`/relative/`..` lookups, instantiation order, shared/local
  resource identity, mutation isolation, rename path updates, and reload reset/identity. The
  scenario is `scene-composition.json`.
- `fixtures/signals` covers user signals, connection flags, bound `Callable` arguments, emission
  order, mutation during emission, one-shot and deferred connections, receiver `free`/
  `queue_free`, weak references, stale callable invalidation, deferred call flush points, nested
  deferred calls, and stored `.tscn` connections with binds/unbinds/flags. The scenarios are
  `signal-delivery.json`, `lifetime-free.json`, `deferred-calls.json`, and
  `stored-connections.json`.
- `fixtures/scene-tree` covers SceneTree lifecycle and processing. The scenarios are
  `scene-tree-lifecycle.json` (stored lifecycle signals logged through groups across load,
  detach/readd, rename, reparent, `queue_free`, and `free`), `scene-tree-probes.json`
  (probe lifecycle phases interleaved with watched Node signals and frame processing/freeing),
  `scene-tree-processing.json` (process modes, inherited modes, pause, priorities, processing
  flags, SceneTree properties/methods/frame signals), `scene-tree-frames.json` (deferred flush
  points from before-frame/process_frame/physics_frame callbacks and `queue_free` delete timing),
  and `scene-tree-errors.json` (invalid add/remove/reparent operations produce
  `scenario.tree_invalid`/`scenario.argument_invalid` without corrupting the tree).
- `fixtures/timers` covers `Timer` behavior; the scenarios are `timer-behavior.json` (autostart,
  one-shot, wait time, pause, idle/physics callback modes, manual start/stop, timeout signal
  timing and frame order, time_left snapshots, process modes and tree pause) and
  `timer-modes.json` (detached Timer property/method round-trips, paused/resumed behavior,
  callback switching, `ignore_time_scale` property state, timeout signal connections, and
  timer/dispatch ordering).
- `fixtures/root-viewport` and `fixtures/root-viewport-transparent` cover canonical root
  viewport rendering from custom viewport size, clear color, and transparent background
  settings. The scenarios are `root-viewport-capture.json` and
  `root-viewport-transparent-capture.json`; their golden `capture_profile` records the mirrored
  Godot PNG+WAV movie profile (`godot_png_wav_movie`, fixed 60 fps, mix rate 44100, RGBA8 PNG
  frames, 32-bit PCM WAV audio, pinned commit/version, renderer `Metal 4.0 - Forward+`,
  rendering driver `metal`, rendering method `forward_plus`, build
  `template_debug arm64 render-capable`, recorded canonical oracle BLAKE3 digest as provenance,
  license, digest algorithm, generator),
  and each `captures` entry records frame metadata, sidecar path and BLAKE3 digest, exact or
  tolerance image policy (`max_channel_delta`, `max_mismatch_ratio`), profile, origin,
  generator, and license. Sidecars live under `conformance/captures/<case>/<name>.png` and are
  covered by the provenance manifest as `capture_sidecar` entries. Audio capture entries use
  `kind: "audio"`, `name`, `frame`, `sample_rate`, `channels`, `sample_count`,
  `format: "wav_pcm_s32le"`, sidecar path under `conformance/captures/<case>/<name>.wav`,
  BLAKE3 digest, exact or tolerance policy (`max_sample_delta` in `0..2`, normalized
  `max_over_tolerance_ratio` in `0..1`), profile, origin, generator, and license.
- `fixtures/tilemap` and `fixtures/tilemap-bad` cover `TileSet`/`TileMapLayer` atlas tiles,
  transforms, layer composition/modulation, physics/navigation data, and malformed or
  unsupported diagnostics; `tilemap-cells` and `tilemap-resources` are pinned-oracle
  scenarios (including a 64x64 capture), while `tilemap-physics-nav`,
  `tilemap-diagnostics`, and `tilemap-limits-diagnostics` are explicitly labelled
  `bloodot-runtime` goldens.
- `fixtures/sprite2d` and `fixtures/sprite2d-transformed` cover `Sprite2D` textured rendering
  against the pinned Godot oracle: `sprite2d-render.json` captures centered, flipped, framed,
  region, uncentered/offset, scaled, alpha-blended, missing/invisible/empty-region, and
  nearest-filtered sprites with exact pixel policy; `sprite2d-transformed.json` captures a
  rotated/scaled parent transform with a declared tolerance policy (`max_channel_delta` 1,
  `max_mismatch_ratio` 0.005); `sprite2d-reflection.json` exercises property/method
  round-trips, invalid frame no-ops, texture clear/restore, and unsupported-member diagnostics.
- `fixtures/canvasitem-composition`, `fixtures/canvasitem-clipping`,
  `fixtures/canvasitem-texture-modes`, and `fixtures/canvasitem-pixel-snap` cover CanvasItem
  composition against the pinned oracle: `canvasitem-composition.json` exercises overlap/tree
  order, hidden subtrees, modulate/self-modulate stacking, behind-parent ordering, top-level
  transforms, relative/absolute z ordering, and nested y-sort; `canvasitem-clipping.json`
  exercises clip-only and clip-and-draw alpha masks with overlapping children;
  `canvasitem-texture-modes.json` exercises project/parent/item texture filter and repeat
  inheritance, region clamping, and a runtime filter change across two captures (with declared
  `max_channel_delta` 1 and `max_mismatch_ratio` 0.005 tolerance for hardware linear-filter
  rounding); `canvasitem-pixel-snap.json` exercises transform and vertex snapping on rotated,
  skewed, fractional, and textured sprites (also `max_channel_delta` 1,
  `max_mismatch_ratio` 0.005).
- `fixtures/subviewport` covers `Viewport`/`SubViewport` offscreen render targets and
  `ViewportTexture` against the pinned oracle: `subviewport-render.json` captures root displays
  and direct target captures by name, absolute path, and object variable; exercises always/once/
  disabled/re-armed update modes, resize/set_size, transparent-background toggling, independent
  root and subviewport camera transforms, nested `SubViewport` composition, runtime
  `get_texture()` assignment, `ViewportTexture` path property/method reflection, unsupported
  viewport member diagnostics, and post-free target/texture invalidation diagnostics. Its
  golden captures include 64x64 root frames and smaller SubViewport target frames.
  Known presentation divergences: nested `ViewportTexture` composition samples settle after
  advancing frames (the oracle can show a one-frame transient), and after freeing a displayed
  `SubViewport` Bloodot clears the texture and reports capture invalidation diagnostics rather
  than drawing Godot's white placeholder.
- `fixtures/camera2d` covers `Camera2D` framing and selection against the pinned oracle:
  `camera2d.json` exercises default, zoom/offset/anchor, rotated, and ignore-rotation captures,
  property/method round-trips, current-camera selection across enable/disable/`make_current`
  and fallback, follow-viewport `CanvasLayer.get_final_transform`, and unsupported-member
  diagnostics.
- `fixtures/canvaslayer` covers `CanvasLayer` against the pinned oracle: `canvaslayer.json`
  exercises layers above/below the root canvas and reordering, `visible`/`show`/`hide` and
  `visibility_changed`, `offset`/`rotation`/`scale`/`transform` round-trips, follow-viewport
  scale transform/capture, and unsupported-member diagnostics.
- `fixtures/stretch-disabled`, `fixtures/stretch-ignore`, `fixtures/stretch-keep`,
  `fixtures/stretch-keep-width`, `fixtures/stretch-keep-height`, `fixtures/stretch-expand`, and
  `fixtures/stretch-viewport` cover every root stretch mode and aspect (plus scale factors) in
  `stretch-disabled.json`, `stretch-ignore.json`, `stretch-keep.json`, `stretch-keep-width.json`,
  `stretch-keep-height.json`, `stretch-expand.json`, and `stretch-viewport.json`. Each scenario
  captures the initial frame, resizes the root `Window` to wide and tall dimensions, and
  verifies root size snapshots, render dimensions, and pixel output; `stretch-keep.json` also
  resizes through `Window.set_size`.
- `fixtures/audio`, `fixtures/audio-flac`, and `fixtures/audio-bad` cover audio conformance. The
  oracle-compared scenarios are `audio-streams.json` (resource/player property and method
  reflection, `finished` watch, and silent audio capture), `audio-capture.json` (44.1 kHz
  pass-through WAV capture, immediate/frame playback positions, prefetch offset, and `finished`
  timing), `audio-playback.json` (forward loop capture across frame boundaries and stop state),
  and `audio-mix.json` (volume/pitch resampled capture, playback position, pause/resume state,
  and seek/play position). The runtime-generated scenarios are `audio-flac-import.json` (FLAC
  `.import` force-mono/loop options, canonical PCM decode, length, and member round-trips) and
  `audio-diagnostics.json` (malformed, unsupported-container/format, limit, missing file,
  unsupported extension, and bad `.import` sidecar diagnostics). `fixtures/audio-buses` adds the
  oracle-compared `audio-bus-controls.json` (AudioServer bridge and AudioBusLayout reflection,
  bus add/remove/move/layout round-trips) and the exact captured `audio-bus-mix.json`,
  `audio-bus-volume.json`, `audio-bus-mute.json`, `audio-bus-solo.json`, and
  `audio-bus-fallback.json` routing cases, plus the runtime-generated `audio-bus-diagnostics.json`
  for unsupported layout effects and unknown bus properties. All audio capture sidecars use
  exact policies; repeated runs produce byte-identical traces and WAV sidecars.
- `fixtures/movie` covers the PNG+WAV movie workflow against the pinned oracle:
  `movie-capture.json` loads a `Sprite2D` plus autoplaying embedded `AudioStreamWAV` scene,
  advances two fixed frames, and captures both root-viewport frames and cumulative stereo audio.
  The golden `captures` sidecars (`frame-0.png`, `frame-1.png`, `audio-0.wav`, `audio-1.wav`) are
  oracle-derived through Godot's PNG+WAV movie profile and covered by the provenance manifest.
  Offline `blood test` also runs `run --headless --write-movie` twice on this fixture, checks
  numbered frame naming/count, WAV sample count and stereo rate/budget, byte-identical repeated
  output, and compares the CLI movie frames and WAV against the oracle-derived golden sidecars;
  `--verify-release` repeats the CLI movie parity probe through the release binary and checks
  `cli.movie_unsupported`/`cli.movie_invalid` statuses.
- `fixtures/node2d` covers `Node2D`/`CanvasItem` state without drawing; the scenario
  `node2d-state.json` exercises nested transforms, global transform extraction/setters,
  `translate`/`global_translate`/`rotate`/`apply_scale`/`move_local_x`/`move_local_y`,
  `to_local`/`to_global`, visibility propagation and `visibility_changed`/`hidden` signals,
  `top_level`, modulate/self-modulate, z-order/ordering properties, reflection get/set,
  methods, and tree child ordering. Repeated runs of lifecycle, processing, timer, and Node2D
   scenarios (with explicit `--fixed-fps` and `--seed`) are checked for byte-identical traces.
- `fixtures/script-created` and `script-created-nodes.json` cover script-created nodes: a scene
  script creates a `Node`, attaches a script, connects its signal before insertion, adds it to
  the tree, awaits a signal emitted after a frame from the child coroutine, observes lifecycle
  exit, and queues the node free.
- Script conformance cases use the same scenario seam and case registry as Stage 1/2. The
  fixtures under `fixtures/script-*` cover language parsing/analysis/runtime, functions,
  classes/inheritance/static/abstract members, built-ins/utilities/global enums, callables/
  lambdas/signals, await/coroutine cancellation and backtraces, script resources and
  `preload`/`load`, attachment/replacement, lifecycle/process/input callbacks, script-created
  nodes, diagnostics/warnings/limits, and presentation/audio changes; `fixtures/global-classes`
  and `fixtures/autoload-*` cover the global class cache and autoload startup cases. Oracle
  regeneration uses `conformance/oracle/oracle_driver.gd` with public `Logger`/
  `OS.add_logger` in-process output/diagnostic capture and no stdout scraping or private
  internals. Goldens with oracle parity carry the Godot oracle provenance block; Bloodot-only
  diagnostic/warning/backtrace/limit goldens are explicitly marked `"generator":
  "bloodot-runtime"` and `runtime_only: true` with per-case reasons in provenance. Normal
  `blood test` never launches Godot; `--verify-release` verifies all 160 registered cases
  through the release binary offline. The upstream GDScript corpus triage above records every
  included, adapted, and excluded upstream file and the known divergences; see "Out of scope"
  for excluded subsystems.
- `conformance/oracle/oracle_driver.gd` is the GDScript oracle driver. It uses only public Godot
  APIs, extends `SceneTree`, writes the same normalized JSONL trace to an output file, and lives
  outside the Blood runtime packages. It mirrors `SubViewport` properties/methods,
  `ViewportTexture` path reflection, and capture target resolution by root, relative/absolute
  node path, or object variable. Regeneration runs the oracle with `--fixed-fps 60` so
  exactly one physics tick occurs per scenario frame; probe and `watch_signal` instrumentation
  emit `probe` and `signal_emitted` events at real engine lifecycle/phase points. The driver's
  JSON writer normalizes finite non-integral floats identically to Bloodot (fixed 18-decimal
  rounding with trailing-zero trimming). For capture scenarios it accepts `--capture-dir`;
  `capture_frame` resolves root, scene-relative/absolute `SubViewport` paths, and viewport
  object variables, reads the selected viewport texture, and saves PNG sidecars (reporting the
  actual image dimensions after root resize/stretch), while `capture_audio`
  records `audio_captured` metadata and the harness extracts the canonical WAV prefix from the
  movie writer's `movie.wav` (with `--write-movie`). It loads WAV resources via
  `AudioStreamWAV.load_from_file`, restricts audio properties/methods to the supported surface,
  and handles loop/prefetch playback positions from Godot's public API.
 - `conformance/goldens/*.json` record the scenario path and BLAKE3, the fixture path and per-file
  BLAKE3 hashes, the pinned Godot reference commit/version, the oracle binary version, renderer,
  rendering driver, build identity, and the canonical artifact's recorded BLAKE3 digest (provenance
  of the golden-generating build, not a requirement on the oracle binary supplied to `--oracle`),
  and the expected trace lines. Capture
  goldens additionally record `capture_profile` (with the same oracle identity/digest) and
  `captures`;
  offline tests decode sidecars, verify BLAKE3 digests and trace-event metadata, run Bloodot with
  an isolated `--capture-dir` twice for determinism, compare image pixels under the declared
  policy, and report dimensions, per-channel maximum deltas, mismatch count/ratio, and dirty
  rectangle on failure; audio sidecars are decoded as 32-bit stereo WAV, checked for rate,
  channel, and sample-count equality, and compared by maximum normalized sample delta and
  over-tolerance sample ratio (with an exact zero-delta policy where declared). The offline test recomputes all hashes, requires the golden set to match
  `conformance/cases.json`, checks the pinned upstream commit/version and oracle version, and
  compares the trace byte-for-byte, so tampering with or removing provenance from a golden
  fails comparison.
- `conformance/scenarios/window-display-reflection.json` (fixture `fixtures/window-settings`)
  covers the new project window settings and the supported `Window`/`DisplayServer` members
  through the oracle-compared trace, including explicit unsupported-member diagnostics.
- `conformance/scenarios/input-transitions.json`, `input-pointer-mapping.json`, and
  `input-diagnostics.json` (fixture `fixtures/input`) cover the keyboard/mouse/focus input
  queue, `Input`/`InputMap` state, project `[input]` actions, pointer mapping across resize and
  stretch, deterministic `inject_input` payloads, and input diagnostics through the
  oracle-compared trace. Their oracle runs are headless and deterministic; the oracle driver
  flushes injected events immediately before each `frame_started` like Bloodot.
- `conformance/cases.json` entries may carry an optional `scene_override`, recorded in the
  golden's `scenario` object as `scene_override`; regeneration passes it to the oracle driver as
  `--scene-override` and tests pass it to Bloodot as `--scene`.
- The fixture directory is never mutated by the oracle: regeneration copies the fixture into a
  temporary directory before running Godot.

Golden regeneration and live oracle verification are explicit and require a Godot oracle
binary. Run from the repository root:

```sh
blood build bloodot.conformance.main -o ./bloodot-conformance
conformance/oracle/build_oracle.sh /path/to/godot-source-checkout   # optional rebuild
./bloodot-conformance --oracle /tmp/godot-pinned/bin/godot.macos.template_debug.arm64
./bloodot-conformance --oracle /tmp/godot-pinned/bin/godot.macos.template_debug.arm64 --verify
./bloodot-conformance --verify-release ./bloodot
```

The upstream GDScript corpus manifest and derived fixture scripts can be regenerated or verified
from a pinned Godot source checkout and a built Bloodot binary (default repo-relative
`./bloodot`, or pass `--bloodot <path>`):

```sh
python3 conformance/oracle/generate_upstream_corpus.py --godot-source /tmp/godot-pinned --bloodot ./bloodot --write
python3 conformance/oracle/generate_upstream_corpus.py --godot-source /tmp/godot-pinned --bloodot ./bloodot --check
```

`conformance/oracle/build_oracle.sh` reproduces the pinned render-capable oracle from an
existing Godot source checkout (default `$GODOT_SOURCE` or `/tmp/godot-pinned`; no cloning or
network access). It verifies the checkout HEAD is the pinned commit
`b729a56c899680fdc5093270d727c5c8f31479a9`, requires SCons on `PATH` or via `$SCONS` (failing
with install instructions when absent), runs the exact command
`scons platform=macos target=template_debug arch=arm64 metal=yes vulkan=no opengl3=no disable_path_overrides=no`,
 and checks the built binary reports `4.9.dev.custom_build.b729a56c8` (printing its BLAKE3 when
`b3sum` is available; a rebuild digest may differ from the recorded canonical
`282864e86dcec6d9f780a86273855ddcfada706255419ba6477ad4dc0d2d551e` across hosts/compilers and
that digest is recorded provenance of the canonical artifact only). It is macOS arm64 only.

Both oracle commands require a binary whose `--version` matches the pinned Godot
`4.9.dev` commit `b729a56c8...`. The renderer capability probe runs only when capture cases are
selected: a temporary minimal Godot project is run with
`--display-driver macos --rendering-driver metal`, and stdout must contain
`BLOODOT_ORACLE_PROBE=metal,forward_plus`. Structural-only oracle runs stay headless and never
run the display probe. A wrong-version oracle exits 1 before running cases or writing goldens.
Dummy-renderer builds with the same version string fail with a diagnostic naming the dummy
renderer, the render-capable oracle requirement, `conformance/oracle/build_oracle.sh`, and the
pinned commit; missing display-session failures are reported separately as
`oracle capture session unavailable`. Equivalent render-capable Metal Forward+ rebuilds are
accepted regardless of binary digest (the canonical artifact digest remains recorded provenance).
Capture scenarios require a display-capable pinned Godot session; if the oracle cannot create a
display or exits non-zero, regeneration and verification fail with a case-specific diagnostic
before changing goldens. Regeneration
  rewrites every golden in `conformance/cases.json` deterministically, copies oracle capture
  sidecars to `conformance/captures/<case>/<name>.png` or `.wav` (extracting canonical WAV
  prefixes from the movie writer), preserves declared image and audio policies, and refreshes
  `metadata/provenance_manifest.json`. With `--verify`, the harness runs each scenario
through the oracle on a temporary copy of its fixture (with an isolated oracle capture directory
for capture scenarios) and through Bloodot against the original fixture with isolated cache,
trace, and capture paths, then requires the oracle version to match the golden, the oracle trace
to match the checked-in golden, Bloodot's trace to match the oracle, capture sidecars to match
the golden under their image policy, and each fixture's file hashes to be unchanged. A mismatch
exits 1 with a case-specific diagnostic including the image diff summary; success prints one
  `ok <case> (oracle)` or `ok <case> (bloodot-only)` line per case and separate counts such as
  `verified 72 conformance cases against oracle 4.9.dev.custom_build.b729a56c8; verified 10
  Bloodot-only cases against runtime goldens`. Oracle-derived goldens record
  `"generator": "bloodot-conformance --oracle"` plus their Godot oracle provenance block;
  runtime-generated goldens (for Bloodot-only synthetic classes, import/diagnostic traces, and
  PNG buffer codec bytes) record `"generator": "bloodot-runtime"` without a Godot oracle block
  and are verified against Bloodot only. Audio-only capture profiles record the fixture
  project's viewport resolution (Godot default `1152x648` when unset).
Normal `blood test` runs remain offline, never invoke the oracle binary or network, and do not
require `.Process`; release verification is the offline `--verify-release` command above.
Capture oracle regeneration and verification are macOS arm64 jobs (display-capable Metal);
the Linux x64 tier-one gate runs the same offline tests and release verification against the
checked-in oracle-derived goldens/captures and never needs Godot or a display server.

## ClassDB descriptors, provenance, and supported surface

- `metadata/godot_classdb_api.json` is the checked-in deterministic ClassDB API dump generated
  from the pinned template-debug binary with `conformance/oracle/dump_classdb.gd` using public
  `ClassDB` APIs (the template binary has no `--dump-extension-api`). It records the pinned
  commit/version and sorted class descriptors: inheritance, instantiable flag, methods with
  arguments/defaults/flags/return types, properties with getters/setters/defaults, signals,
  enums, and constants.
- `metadata/godot_classdb_provenance.json` records the source path, BLAKE3, commit, version, and
  class count. `core/classdb_generated.blood` embeds the same descriptors and provenance
  constants; `bloodot-conformance --generate-classdb` regenerates it deterministically from the
  API dump and refreshes `metadata/provenance_manifest.json` when using the default paths.
- `metadata/godot_extension_api.json` is the checked-in built-in value/utility baseline derived
  offline from the pinned Godot source documentation (`doc/classes/@GlobalScope.xml`,
  `modules/gdscript/doc_classes/@GDScript.xml`, `core/variant/variant_utility.cpp`, and the
  built-in class XML files) because the pinned template-debug binary has no editor-only
  `--dump-extension-api`. It records the pinned commit/version, license, per-source-file SHA-256
  hashes, source digest, 38 built-in classes, 130 utility functions, 15 global constants, and 22
  global enums. `metadata/godot_extension_api_provenance.json` records the generator and
  provenance, `core/extension_api_generated.blood` embeds the same descriptors and provenance
  constants, and `bloodot-conformance --generate-extension-api` regenerates both deterministically
  from the metadata. Stage 3 scripting implements constructors, members, methods, operators,
  constants/enums, typed containers, packed arrays, and global utilities for the supported
  built-in value types (`bool`, `int`, `float`, `String`, `StringName`, `NodePath`, vectors,
  `Rect2`, `Transform2D`, `Color`, `Array`, `Dictionary`, `Packed*Array`, `Callable`, and
  `Signal`), with `load`/`preload` as global resource functions and all pinned global enums and
  constants resolved from this baseline. Metadata-known but unimplemented built-ins, methods,
  and utilities fail with stable `.Unsupported` diagnostics
  (`script.builtin_unsupported`, `script.utility_unsupported`) and analyzer errors, while unknown
  names follow ordinary script diagnostics. `print` emits `script_output`; `printerr` and
  `push_error` emit nonfatal `runtime` diagnostics (`script.printerr`, `script.push_error`) and
  `push_warning` emits `script.push_warning` with warning severity. `_to_string` is consulted for
  script objects in print, `str`, and string formatting.
- GDScript diagnostics use normalized `res://` paths with phase, severity, stable code, line,
  column, function, and message. Project `[debug] gdscript/warnings/*` settings control
  enablement, per-warning levels (`0` ignore, `1` warning, `2` error), directory rules, and
  `treat_warnings_as_errors`; `@warning_ignore`, `@warning_ignore_start`, and
  `@warning_ignore_restore` suppress warnings by pinned warning name. Warning diagnostics use
  `script.warning_<setting>` and escalate to fatal load errors when configured as errors; the
  pinned warning table has 52 settings/default levels and the analyzer currently emits the 27
  implemented settings listed under Diagnostics.
  Deterministic limits report `script.limit_exceeded` for source/token/AST/dependency/class/
  diagnostic/call-depth/coroutine/instruction budgets without partial script publication.
  Runtime script errors emit the normalized `script_diagnostic` event plus a deterministic
  `script_backtrace` event whose `frames` are ordered innermost first with `res://` paths,
  line, column, and function names. Nested calls and resumed coroutines capture caller frames;
  invalid coroutine state and freed-object access abort only the active call/coroutine, return
  the Godot default result, and continue engine execution. Godot's `ScriptBacktrace` exposes
  file/function/line but no source column, so oracle comparisons normalize diagnostic columns
  to 0; Bloodot keeps exact columns in its own diagnostics and traces. Warning settings
  configured on `fixtures/script-warnings-config` and `fixtures/script-warnings-error` are
  covered by the runtime-only goldens `script-warnings-config.json` and
  `script-warnings-error.json`; nested and freed-object backtraces are covered by the
  runtime-only golden `script-runtime-backtrace.json`.
- `metadata/supported_surface.json` is the checked-in supported-surface manifest. It records the
  pinned ClassDB path/BLAKE3 and extension-API path/BLAKE3/SHA-256 digest, links every supported
  class, member, built-in, utility, global enum, global constant, format, flag, and diagnostic
  code to conformance or metadata evidence, and lists supported classes and direct members,
  built-ins (including `Signal` methods), utilities (including `load`/`preload`), all 22 global
  enums, all 15 global constants, scenario-evidenced diagnostic codes, formats, and flags.
  `supported_builtins` methods, global enums, constants, formats, flags, and diagnostics are
  validated against the pinned extension API/baselines by `blood test`; claims without evidence
  or stale baseline hashes fail. Scripting flags include `gdscript-language`, `gdscript-analyzer`,
  `gdscript-compiler-vm`, `gdscript-builtins`, `gdscript-callables`, `gdscript-signals`,
  `gdscript-await-coroutines`, `gdscript-script-resources`, `gdscript-script-attachment`,
  `gdscript-lifecycle`, `gdscript-input-callbacks`, `gdscript-native-surface`,
  `global-script-class-cache`, `gdscript-warning-config`, `gdscript-warning-as-error`, and
  `script-runtime-backtrace`, alongside the earlier Stage 1/2 flags (`headless`, `timers`,
  `node2d-state`, `deterministic-runs`, `canvasitem-*`, `camera2d-framing`,
  `canvaslayer-layering`, `root-stretch`, `root-window-resize`, `audio-*`, `write-movie`,
  `capture-output-safety`, `keyboard-mouse-input`, `inputmap-actions`, `pointer-mapping`,
  `scenario-input-injection`, upstream corpus flags, and the remaining presentation/binary
  flags). Supported classes include
  `Object`, `RefCounted`, `Resource`, `Gradient`, `PackedScene`, `ConfigFile`, `WeakRef`, `Node`,
  `CanvasItem`, `Node2D`, `Sprite2D`, `Camera2D`, `CanvasLayer`, `Timer`, `MainLoop`,
  `SceneTree`, `Viewport`, `SubViewport`, `Window`, `Input`, `InputMap`, `DisplayServer`,
  `AudioServer`, `AudioBusLayout`,
  `AudioStream`, `AudioStreamWAV`, synthetic `AudioStreamFLAC`, and `AudioStreamPlayer`; every
  supported class's ancestors are also required to be present in the manifest. Audio formats
  are `wav_source`, `flac_source`, `audio_import_sidecar`, `audio_import_cache`, and
  `audio_bus_layout`; capture and movie output formats are `png_capture`, `wav_capture`, and
  `movie_png_wav`; `input_map_project_settings` records project `[input]` action/binding
  support; `autoload_project_settings` and the `autoload-singletons` flag record project
  `[autoload]`/`[autoload_prepend]` singleton support; `gd_script_source`,
  `gd_script_uid_sidecar`, and `global_script_class_cache` record `.gd` source, `.gd.uid`, and
  read-only `.godot/global_script_class_cache.cfg` support; unsupported
  direct members such as `AudioStreamPlayer.get_stream_playback`, `AudioStreamWAV.get_tags`,
  `AudioStreamWAV.load_from_file`, `Camera2D.limit_enabled`, `Camera2D.get_limit`,
  `CanvasLayer.custom_viewport`, `CanvasLayer.get_canvas`, and `AudioStream.can_be_sampled` are
  reported as unsupported. `SceneTree.get_root` and root `Window` size resizing expose root
  viewport framing; `Window` also exposes size, position, mode, title, visibility, borderless,
  always-on-top, unresizable, current-screen, focus, centering, attention, window-id, and
  pointer-position members (`get_mouse_position` returns the mapped root viewport pointer
  position); `Input` exposes the keyboard/mouse/action state, strength, axis/vector, mask,
  velocity, `is_anything_pressed`, action press/release methods, and the `mouse_mode` property
  listed in the input contract;
  `InputMap` exposes `has_action`, `action_get_deadzone`, and `action_set_deadzone`; all other
  Input/InputMap members are reported unsupported;
  `DisplayServer` exposes the deterministic headless screen/window metadata and control methods
  (`get_name`, `has_feature`, screen queries, window size/position/mode/title/focus/can-draw/
  attention), while unsupported members such as `screen_get_usable_rect` fail with
  `scenario.method_unsupported`.
  `core/surface_generated.blood` embeds the self-contained capability report (including
  ClassDB/extension-API baseline paths/hashes/digest, supported and unsupported classes/members,
  supported and unsupported built-ins/utilities/enums/constants, diagnostics, formats, and
  flags); `bloodot-conformance --generate-surface` regenerates it from the manifest and baseline
  dumps, failing if the manifest baseline hashes/digests are stale.
  `bloodot capabilities` prints that report without reading host metadata files.
- Stage 4 3D rendering slice: supports `Node3D`, `VisualInstance3D`,
  `GeometryInstance3D`, `MeshInstance3D`, `Camera3D`, `Mesh`, `PrimitiveMesh`, `BoxMesh`,
  `SphereMesh`, `PlaneMesh`, `QuadMesh`, `CapsuleMesh`, `CylinderMesh`, `ArrayMesh`,
  `BaseMaterial3D`, `StandardMaterial3D`, `Light3D`, `DirectionalLight3D`, `OmniLight3D`,
  `SpotLight3D`, `WorldEnvironment`, `Environment`, `Sky`, and `ProceduralSkyMaterial` with
  transform composition/quaternion/basis decomposition, Camera3D perspective/orthogonal
  projection and ray queries, primitive mesh generation, `ArrayMesh.add_surface_from_arrays`
  (triangles only), material/light/environment property and method reflection, binary
  `.res`/`.scn` loading of these classes, and deterministic scenario property, method, and
  resource lifecycles. `fixtures/stage4-scene3d` covers the unlit slice; the oracle-derived
  structural scenario `stage4-scene3d` matches the pinned oracle trace, while
  `stage4-scene3d-runtime`, `stage4-scene3d-binary`, and `stage4-scene3d-diagnostics` are
  explicitly Bloodot-only (`generator: "bloodot-runtime"`) goldens/captures with no Godot pixel
  parity claim. `fixtures/stage4-lighting3d` and its oracle-derived structural scenario
  `stage4-lighting3d` match the pinned oracle trace; `stage4-lighting3d-runtime`,
  `stage4-lighting3d-diagnostics`, and `stage4-lighting3d-limits` are explicitly Bloodot-only
  (`generator: "bloodot-runtime"`) goldens/captures with no Godot pixel parity claim.
  `fixtures/stage4-viewport3d` covers root 3D frames, independent 3D `SubViewport`
  cameras/aspect/resize/update modes, transparent backgrounds, nested `ViewportTexture`
  composition, UI overlays, scripted viewport/camera/texture access, and windowed live
  presentation with resize; its oracle-derived structural scenario `stage4-viewport3d` matches
  the pinned oracle trace, while `stage4-viewport3d-runtime` is an explicitly Bloodot-only
  (`generator: "bloodot-runtime"`) capture golden with no Godot pixel parity claim.
  `fixtures/stage4-viewport3d-diagnostics` and `stage4-viewport3d-diagnostics` cover malformed
  SubViewport size/update-mode/texture/unsupported-property diagnostics, the deterministic
  count/pixel limits, and 3D composition cycles (Bloodot-only). Windowed `run` presents the
  same canonical root 3D and composed `ViewportTexture` frames as headless movie output, and a
  window resize re-renders the root 3D projection at the new viewport dimensions. The
  reference renderer preserves the exact unlit path for legacy materials, and adds a
  deterministic approximation for lit materials: `shading_mode = 1` Lambert diffuse plus
  Blinn-Phong specular from metallic/roughness, ambient from Environment sources, additive
  emission with optional textures, and roughness/metallic/emission texture red-channel
  modulation. Directional, omni, and spot lights use color, energy, cull masks, range
  attenuation, spot cones, and optional 64×64 deterministic shadow maps (directional
  orthographic auto-bounds, omni 6-face cube, spot perspective; bias `0.003`; shadow opacity
  multiplier). Environment supports background clear/color/procedural sky gradients, ambient
  sources, exponential/depth fog, and linear/Reinhard/filmic/ACES tone mapping with exposure and
  white point; unsupported material features (`normal_enabled`, rim, clearcoat, anisotropy, AO,
  heightmap, backlight, refraction, detail, billboard, BlendMode/DiffuseMode/SpecularMode
  overrides, emission operators, transparency 3/4, shading_mode 2) and advanced environment
  modes (background 3/4/5, AgX tonemap, glow/SSR/SSAO/SSIL/SDFGI/volumetric fog/adjustments)
  report stable `render3d.material_unsupported`/`render3d.unsupported` diagnostics. Deterministic
  limits are 65,536 vertices, 196,608 indices, 32 surfaces, 16 subdivisions, 128 radial segments,
  64 rings, 4,096 instances, 250,000 triangles, 8 visible lights, 4 shadowed lights, and 4,096
  shadow-casting triangles; violations report `render3d.mesh_limit_exceeded`,
  `render3d.limit_exceeded`,   `render3d.property_invalid`, `render3d.resource_invalid`,
  `render3d.mesh_invalid`, `render3d.mesh_unsupported`, `render3d.material_unsupported`, or
  `render3d.unsupported`. Frustum projection, ArrayMesh text `.tres` authoring, and advanced
  renderer features remain explicit unsupported diagnostics or later-stage work.
- glTF 2.0 import: supports JSON `.gltf`, binary `.glb`, embedded data-URI buffers and
  images, external buffer/image dependencies, node hierarchy with TRS/matrix transforms,
  `TRIANGLES` primitives with `POSITION`/`NORMAL`/`TEXCOORD_0`/`JOINTS_0`/`WEIGHTS_0`
  (area-weighted normal generation, winding conversion, normalized 4-weight skinning),
  metallic-roughness PBR materials/textures, perspective/orthographic cameras,
  `KHR_lights_punctual` directional/omni/spot lights, skins with joints and inverse bind
  matrices, and `translation`/`rotation`/`scale` animation channels with LINEAR/STEP
  interpolation. Imported skins become `Skin` resources, joint hierarchies become `Skeleton3D`
  nodes with glTF joint order and bind poses, and animations become `Animation` resources in an
  `AnimationLibrary` exposed through a generated `AnimationPlayer`; the reference 3D renderer
  performs deterministic CPU linear-blend skinning and `Skeleton3D` bone methods/poses are
  available through binding and scripts. `.import` sidecars support deterministic root options
  (`nodes/root_name`, `nodes/root_type`); imports use an isolated, content-addressed cache with
  corruption recovery and dependency/option invalidation. Deterministic skin/animation limits
  are 64 skins, 256 joints per skin, 1,024 total joints, 64 animations, 256 channels/samplers/
  tracks per animation, 4,096 keys per track, 32,768 total keys, and 3,600 seconds per clip;
  violations report `gltf.limit_exceeded`. Invalid skin data/weights/joint references report
  `gltf.skin_invalid`, invalid animation data reports `gltf.animation_invalid`, morph `weights`
  channels report `gltf.morph_unsupported`, and unsupported skin/animation forms (including
  `CUBICSPLINE` interpolation and multi-set `JOINTS_1`/`WEIGHTS_1`) report
  `gltf.skin_unsupported`/`gltf.animation_unsupported`. Draco/KTX2/BasisU/meshopt compression,
  sparse accessors, and other extensions remain rejected with stable `gltf.*`,
  `import.option_unsupported`, and `import.sidecar_malformed` diagnostics.
  `fixtures/stage4-gltf`, `fixtures/stage4-gltf-bad`, `fixtures/stage4-gltf-skin`, and
  `fixtures/stage4-gltf-skin-bad` back the explicitly Bloodot-only
  (`generator: "bloodot-runtime"`) scenarios/goldens/captures `stage4-gltf`, `stage4-gltf-glb`,
  `stage4-gltf-diagnostics`, `stage4-gltf-skin`, and `stage4-gltf-skin-diagnostics` with no
  Godot parity claim.
- Stage 4 shader slice: `Shader`, `ShaderMaterial`, `Sky`, `WorldEnvironment`, and `Environment`
  integrate a shared Godot Shading Language front end for `canvas_item`, `spatial`, and `sky`
  shaders. Supported source syntax includes uniforms (`bool`, `int`, `float`, `vec2`, `vec3`,
  `vec4`, `sampler2D` with `source_color`, `hint_range`, and sampler filter/repeat hints),
  sampler textures through `texture()`, varyings, constants, helper functions, `if`/`for`/
  `while` control flow, swizzles, constructors, arithmetic, and the deterministic math subset.
  Deterministic shader limits are 64 KiB source, 64 uniforms, 32 functions, 256 loop
  iterations, 16,384 evaluation steps, and 16 call depth; violations report
  `shader.limit_exceeded`. `canvas_item` retains the Stage 4 canvas behavior described above.
  `spatial` supports `vertex()`/`fragment()` with `VERTEX`, `NORMAL`, `UV`, `UV2`, `COLOR`,
  `VIEW`, `FRONT_FACING`, `FRAGCOORD`, `SCREEN_UV`, `SCREEN_PIXEL_SIZE`, `TIME`, `PI`, `TAU`,
  and `E`; fragment outputs are `ALBEDO`, `ALPHA`, `METALLIC`, `ROUGHNESS`, `SPECULAR`,
  `EMISSION`, and `NORMAL` (the reference renderer uses model-space `VERTEX`/`NORMAL` in
  `vertex()` and world-space `VERTEX`/`NORMAL` in `fragment()`, with the interpolated normal as
  the initial `NORMAL` output). Spatial render modes `unshaded`, `blend_mix`/`add`/`sub`/`mul`/
  `premul_alpha`, `cull_back`/`front`/`disabled`, `depth_draw_opaque`/`always`/`never`, and
  `depth_test_disabled` map onto the deterministic 3D renderer, reusing scene lights, shadows,
  environment ambient/fog, alpha blending, and tone mapping. `ShaderMaterial` parameters,
  default textures, code updates, and material sharing update rendered output deterministically.
  `sky` supports `sky()` with `COLOR`/`ALPHA` outputs and `EYEDIR`, `SKY_COORDS`, `SCREEN_UV`,
  `FRAGCOORD`, `TIME`, `PI`, `TAU`, and `E`; `disable_fog` is accepted. A sky shader drives the
  environment background with background energy and tone mapping, and contributes deterministic
  ambient sky light sampled along +Y and +X directions (average scaled by half the background
  energy; reference semantics, no Godot pixel parity claim). Mesh-supplied `UV2` and vertex
  color attributes are not sourced by Stage 4 meshes (inputs default to zero and opaque white;
  the vertex stage may override them). Unsupported shader modes (`particles`, `fog`,
  `texture_blit`), constructs (`light()`, `sky_cover`, matrix/array indexing, includes,
  preprocessor, GPU-only texture functions, extra render modes/built-ins), and mismatched
  shader/material contexts report stable `shader.*` or `render3d.material_unsupported`/
  `render3d.unsupported`/`render3d.resource_invalid` diagnostics without partial material or
  environment state; a `ShaderMaterial` with no shader renders the default material.
  `fixtures/stage4-spatial-shader` and `fixtures/stage4-sky-shader` back the oracle-derived
  structural scenarios `stage4-spatial-shader` and `stage4-sky-shader` (property/method/script
  reflection) plus Bloodot-only runtime/diagnostics scenarios and captures
  (`stage4-spatial-shader-runtime`, `stage4-sky-shader-runtime`, `stage4-shader-diagnostics`,
  `generator: "bloodot-runtime"`) with no Godot pixel parity claim.
- Stage 4 gameplay helper nodes: supports `Path2D`, `Path3D`, `PathFollow2D`, `PathFollow3D`,
  `RayCast2D`, `RayCast3D`, `ShapeCast2D`, `ShapeCast3D`, `SpringArm3D`, `RemoteTransform2D`,
  `RemoteTransform3D`, `CanvasModulate`, `Light2D`, `PointLight2D`, `DirectionalLight2D`,
  `LightOccluder2D`, and `OccluderPolygon2D` through property reflection, shared dispatch,
  idle/physics phase updates, and scenario access. `fixtures/stage4-helpers` backs the
  oracle-derived `stage4-helpers` scenario/golden (PathFollow2D progression, RayCast2D,
  RemoteTransform2D, CanvasModulate, light defaults, and OccluderPolygon2D) and the explicitly
  Bloodot-only `stage4-helpers-runtime` golden (`generator: "bloodot-runtime"`) for ShapeCast
  sampling and SpringArm3D sweep/approximation behavior. 2D canvas lighting applies
  `CanvasModulate`, Light2D ADD/SUB/MIX blends, item masks, z ranges, PointLight2D textures, and
  deterministic hard polygon occluder shadows. Deterministic helper limits are 4,096 curve
  points, 128 cast results, 256 exceptions, 1,000,000 target distance, 1,024 occluder vertices,
  64 lights/occluders per scene, and 4,096 remote path bytes; violations report
  `helpers.limit_exceeded`, `helpers.invalid_resource`, `helpers.unsupported_feature`, or
  `helpers.invalid_configuration`.
- Stage 4 3D particles: supports deterministic seeded fixed-step simulation for
  `CPUParticles3D` and `GPUParticles3D` with shared `ParticleProcessMaterial` parameters,
  point/sphere/box/ring emission shapes, 3D curves/color ramps/split scale, local/world
  emitter transforms, particle flags, draw ordering, one-shot finished signals, and bounded
  limits. 3D particles render through the deterministic reference 3D renderer using each
  emitter's mesh/draw pass, emitter visibility/layers/cull masks, and particle colors, with
  `fixtures/stage4-particles3d`, `fixtures/stage4-particles3d-render`, and explicit
  Bloodot-only (`generator: "bloodot-runtime"`) goldens/captures for
  `stage4-particles3d-surface`, `stage4-particles3d-sim`, `stage4-particles3d-render`,
  `stage4-particles3d-capture`, and `stage4-particles3d-diagnostics`. GPU point emission
  shapes, trails, sub-emitters, additional draw passes, rotation-3D/scale-3D process modes,
  and advanced material features report stable `particles.unsupported_feature` or
  `particles.limit_exceeded` diagnostics without mutating simulation state.
- Input conformance limitations: gamepad/joypad, touch, tablet, IME text, scroll-wheel events,
  `InputEvent` resources, scripts, `Input.warp_mouse`/emulation and other `Input` methods, and
  `InputMap` action editing (`add_action`, `action_add_event`, and related resource-based
  members) are not supported in this stage; `Input.mouse_mode` state/reflection is supported as
  noted above without OS cursor capture. Project `[input]` actions with unsupported event
  classes fail explicitly at load, and scenario access to unsupported members reports the
  documented diagnostics.
- Unsupported classes (everything in ClassDB not claimed by the manifest) and unsupported
  direct members of supported classes, including unsupported `Input`/`InputMap` members and
  other `InputEvent` classes in project `[input]` actions, signals, and methods like
  `Gradient.add_point` or `Resource.changed`) are listed in the capability report. Runtime
  loading of an unsupported resource class, scenario `instantiate` of an unsupported class,
  calls to unsupported methods, and reflection access to unsupported properties fail with
  stable `resource.type_unsupported`, `scenario.class_unsupported`,
  `scenario.method_unsupported`, or `scenario.property_unsupported` diagnostics.

## Licensing, provenance, and rollback

- `LICENSE` is the MIT license for Bloodot. `THIRD_PARTY_NOTICES.md` records the Godot Engine
  MIT copyright and license for the pinned reference baseline and identifies the derived
  reference data: `metadata/godot_classdb_api.json`, `metadata/godot_classdb_provenance.json`,
  `metadata/godot_extension_api.json`, `metadata/godot_extension_api_provenance.json`,
  `core/classdb_generated.blood`, `core/extension_api_generated.blood`,
  `core/surface_generated.blood`, `conformance/goldens/*.json`, the oracle-captured PNG/WAV
  sidecars under `conformance/captures/`, `conformance/upstream_triage.json`, the checked-in
  read-only global script class caches, and the MIT-attributed derived GDScript cases under
  `fixtures/upstream-corpus/`, `fixtures/upstream-warnings/`, and `fixtures/upstream-triage/`.
  All other fixtures under `fixtures/` are original Bloodot projects.
- `metadata/provenance_manifest.json` records the project license, upstream repository,
  reference commit/version, oracle version, oracle renderer/rendering driver/rendering method,
  build identity, BLAKE3 digest, and an entry for every fixture file, class cache, golden,
  derived reference artifact, and generated core metadata module with its origin
  (`original`/`derived`), upstream commit/version, upstream source path where derived,
  generator, license, and BLAKE3 digest. Runtime-only goldens carry `runtime_only: true` in the
  manifest and `"generator": "bloodot-runtime"` in the golden; generated modules use kind
  `generated_metadata`. Checks reject unknown/missing kinds or provenance fields, unlabeled
  runtime-only goldens, stale digests, missing generated entries, and derived fixture entries
  that disagree with `conformance/upstream_triage.json`. Regenerate it
  after fixture, golden, or derived metadata changes with:
  ```sh
  ./bloodot-conformance --generate-provenance
  ```
  `blood test` and `--verify-release` fail if the checked-in manifest is stale or a digest,
  origin, license, or upstream field is missing or mismatched.
- Rollback path: fixture projects are standard Godot text projects and are never modified by
  Bloodot or the oracle (oracle runs use temporary fixture copies). Run the same project
  unchanged with the pinned upstream Godot binary:
  ```sh
  /path/to/pinned-godot --headless --path fixtures/hello --quit-after 1
  ```
  Normal fixture runs only read `project.godot`, `.tscn`, `.tres`, `.res`, `.scn`, `.gd`, and
  the read-only `.godot/global_script_class_cache.cfg` files, and write their isolated cache and
  requested trace output outside the project tree.

## Formats accepted

- `project.godot`: ConfigFile syntax with a required top-level integer `config_version=5` and
  typed application settings (`config/name`, `config/features`, `config/use_custom_user_dir`,
  `config/custom_user_dir_name`, `run/main_scene`). Unrelated sections and values are accessible
  through lookup, including multi-line bracketed values. The `res://` main scene path must stay
  relative to the project (no empty, `.`, or `..` segments, and no backslashes); UID main scenes
  are reported as unsupported.
- Text `.tscn` and `.tres`: `[gd_scene format=3|4 ...]` or
  `[gd_resource type="..." format=3|4]` headers (with optional canonical `uid`), `ext_resource`
  and `sub_resource` declarations, one root `[node name="..." type="Node"]` for scenes or one
  `[resource]` section for resources, quoted/escaped/dotted property names, comments and blank
  lines, and multi-line property values. Resource classes are `Resource`, `Gradient`, and
  `PackedScene`; the loader resolves UIDs (header and `.uid` sidecar) with path fallback and
  relative dependency paths, validates dependencies, types, cycles, and properties atomically,
  and never writes to the project.
- Text UID canonicalization and `ExtResource`/`SubResource` Variant references are exposed by
  `bloodot.formats` (`canonical_uid`, `uid_is_valid`, `parse_variant_with_refs`).
- Binary `.res`/`.scn`: uncompressed `RSRC` format version 6 (engine major 4), required
  named-scene-ID and UID flags, optional real-double flag and big-endian encoding, string table,
  external/internal resource tables, UIDs, binary Variant payloads (including `Rect2` and
  `Transform2D`), and PackedScene `_bundled` node/property/connection records for the supported
  presentation classes and properties. The codec is exposed by `bloodot.formats`
  (`parse_binary_document`, `parse_binary_properties`, `binary_uid_text`, `binary_file_uid`).
- Godot text Variant values (`parse_variant`): `;` comments, `null`/`nil`, booleans, ints and
  floats including `inf`/`-inf`/`nan`, escaped strings with `\uXXXX`/`\UXXXXXX` and surrogate
  pairs, `&"..."`/`@"..."` names, `NodePath(...)`, `Vector2`/`2i`/`3`/`3i`/`4`/`4i`,
  `Color(...)`/`#hex`, untyped and typed `Array`/`Dictionary` forms, all `Packed*Array` types
  (including `Pool*`/`ByteArray` aliases), and strict base64 packed byte arrays. Malformed or
  trailing input reports `variant.malformed` instead of trapping.
- `ConfigFile` text (`ConfigFile.parse`): sections, quoted/escaped keys and sections, `=`
  assignments, trailing comments, top-level section `""`, insertion-ordered sections and keys,
  null value erasure, and atomic parse failure with `config.malformed`.
- GDScript source (`.gd`): read-only `GDScript`/`Script` resources with `.gd.uid` sidecar UIDs,
  content-addressed compilation cache entries, external/resource dependency tracking, and
  transactional load/compile diagnostics; `.gd` files are executable script fixtures and
  scripted project resources as documented under "GDScript scripting".
- Text BMFont fonts (`.fnt`/`.font`) with optional `.fnt.import` sidecars (`importer="font_data_bmfont"`,
  `type="FontFile"`, `scaling_mode` 0-2, `compress` boolean, empty import-time `fallbacks`) and
  RGBA8 PNG atlas pages. Text BMFont binary files, packed/outline/OEM encodings, dynamic fonts
  (`.ttf`, `.otf`, `.woff*`, `.pfb`, `.pfm`, `.ttc`), complex shaping/ligatures, bidirectional or
  RTL text, combining sequences, color emoji, tabs/control characters, and host system fonts are
  rejected with explicit `font.*`/`text.*` diagnostics. Supported `Font`/`FontFile`/`LabelSettings`
  metrics, glyph/kerning queries, `Font.fallbacks`, deterministic horizontal layout (alignment,
  word/arbitrary wrapping, overrun/ellipsis, line spacing, `max_lines`, clipping), and canonical
  text/atlas PNG captures use the runtime font cache and isolated project sandbox.
- Global script class cache (`.godot/global_script_class_cache.cfg`): the single permitted
  read-only `.godot` input, parsed into `class_name` globals; missing/malformed caches leave the
  registry empty and stale entries are trusted/failed as Godot does. Bloodot never writes
  `.godot` and never reads editor/import/UID caches.

Compressed/encrypted binary resources, binary format versions or flags outside the documented
set, additional native node or resource classes, presentation node/resource members outside the
supported surface, embedded/compiled script payloads in binary resources, deep resource
duplication, editor/LSP/hot-reload features, and the other out-of-scope subsystems below are
rejected with explicit diagnostics rather than silently succeeding.

## Out of scope

- Editor, project manager, debugger, profiler, remote inspector, script editor, language
  server, autocomplete/completion, syntax highlighting, documentation generation, script
  templates, and editor-only resource tools.
- Live script hot reload/file watchers, editor `@tool` execution, and editor-side scene
  editing; `@tool` metadata is parsed/reflected only and runtime editor hint is false.
- C#/.NET, GDExtension, other scripting languages, binary compiled script formats, embedded
  scripts in binary resources, script encryption, and export pipelines.
- GDScript binary token mode, `GDScriptTokenizerBuffer` internals, disassembler/decompiler
  output, Godot C++ test harness internals, and requiring a tests/editor-capable oracle build
  or `gdscript_test_runner`.
- Script-facing OS/Logger/FileAccess/DirAccess APIs, source scanning to synthesize global class
  names, and host I/O/process/environment APIs from scripts.
- Multiplayer/RPC transport and networking (`rpc`/`rpc_id` execution; `@rpc` metadata is
  parsed/validated and reflected only), threads/workers, audio effects, and networking.
- Godot 3 legacy syntax/behavior and deprecated compatibility shims beyond pinned 4.9
  diagnostics.
- Native classes/members outside the supported surface and gameplay/3D/UI/animation/
  particle subsystems belonging to later stages; script access to these fails explicitly.
- TileMapLayer/tile-set subsets not listed under "TileMapLayer and tile sets" (multi-cell atlas
  tiles, animations, terrain, custom data, occluders, tile proxies/patterns, kinematic tile
  bodies, one-way/rotating tile colliders, per-cell y-sort clipping).
- Custom main-loop script execution replacing the engine main loop, script-defined export
  templates, real-display smoke runs in the gating tier-one lane (documented above as optional
  and un-gated), and platforms beyond macOS arm64 and Linux x64.
- Bug-for-bug compatibility with unsupported features, undocumented engine internals, or raw
  C++ diagnostics containing host/compiler-specific noise.
