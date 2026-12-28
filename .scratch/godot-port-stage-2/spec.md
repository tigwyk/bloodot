# Bloodot Stage 2: Godot 4.9 Presentation Core in Blood

Status: ready-for-agent

## Problem Statement

Stage 1 proved that Bloodot can load a scriptless Godot 4.9 project, run its scene tree, deliver signals and timers, model `Node2D`/`CanvasItem` state, and match pinned Godot headlessly. It deliberately rejects windowed execution, rendering, input, audio, binary `.res`/`.scn` resources, and imported assets. As a result, a game developer still cannot open a typical 2D Godot project in Bloodot, see a window, inspect rendered frames, interact with it, hear audio, load binary or imported content, or verify presentation behavior against Godot.

Presentation is also where deterministic engine work is easiest to accidentally turn into wall-clock-, GPU-driver-, or audio-device-dependent behavior. Stage 2 must make presentation observable, repeatable, and conformance-tested without sacrificing the read-only project guarantee or the ability to switch back to upstream Godot.

## Solution

Add the Stage 2 presentation slice to Bloodot:

- Windowed and headless execution of scriptless 2D Godot projects, driven by the same fixed-frame clock and lifecycle as Stage 1.
- A deterministic 2D canvas renderer covering `CanvasItem`, `Node2D`, `Sprite2D`, `Camera2D`, `CanvasLayer`, `Viewport`, and `SubViewport`, with canonical RGBA8 frame output and PNG capture.
- Windowing, display settings, keyboard/mouse input, and `Input`/`InputMap` state using Blood's desktop/UI package, with display presentation through Blood's GPU package.
- Audio streams, player nodes, buses, fixed-frame deterministic mixing, WAV/FLAC loading, optional live output, and deterministic WAV audio capture using Blood's audio and FLAC packages.
- Uncompressed binary `.res`/`.scn` loading for the supported surface, plus source asset import into Bloodot's isolated cache for supported image and audio formats.
- A small extension to the existing scenario/trace/golden seam: deterministic input injection, image/audio capture actions, golden capture sidecars with image/audio diff tolerances, and a pinned-Godot capture profile using Godot's PNG+WAV movie writer.
- Explicit diagnostics for unsupported formats, drivers, flags, and options at every boundary, with the project directory left unchanged.

Existing Stage 1 projects, scenarios, CLI behavior, traces, goldens, package boundaries, and tier-one gates remain valid. The supported-surface manifest remains the authoritative statement of what Bloodot implements.

## User Stories

1. As a game developer, I want to run a scriptless 2D Godot project in a window, so that I can see the project running without building upstream Godot.
2. As a game developer, I want to run the same project with `--headless`, so that CI and capture checks work without a display server.
3. As a game developer, I want the project's window title, viewport size, window override size, window mode, resizable, borderless, and always-on-top settings honored, so that the window starts like Godot's.
4. As a game developer, I want command-line window overrides such as windowed/fullscreen mode, resolution, and position, so that I can launch the same project in different window configurations.
5. As a game developer, I want project stretch mode, aspect, and scale settings honored, so that 2D content letterboxes and scales like Godot's root viewport.
6. As a game developer, I want closing the window or reaching a quit limit to end the run cleanly, so that interactive runs do not hang or leak resources.
7. As a game developer, I want unsupported display options and driver names rejected explicitly, so that I never mistake a headless fallback for a working window.
8. As a game developer, I want `Sprite2D` nodes rendered with their textures, centered/offset placement, flip flags, frame grids, and region rectangles, so that ordinary sprite scenes appear correctly.
9. As a game developer, I want `Node2D` position, rotation, scale, skew, and global transforms to affect rendering exactly as they affect reflection, so that Stage 1 transform state drives real pixels.
10. As a game developer, I want `CanvasItem` visibility, `modulate`, `self_modulate`, `show_behind_parent`, `top_level`, `z_index`, `z_as_relative`, clipping, and pixel snapping honored in draw order, so that layered scenes compose like Godot's.
11. As a game developer, I want texture filter and repeat modes to inherit from item to parent to viewport to project defaults, so that nearest/linear and repeat behavior match Godot's.
12. As a game developer, I want `Camera2D` enabled/current selection, zoom, offset, anchor mode, and ignore-rotation behavior to produce the same viewport framing as Godot.
13. As a game developer, I want `CanvasLayer` layer ordering, visibility, transform, and optional viewport following honored, so that HUD and foreground layers separate correctly from world content.
14. As a game developer, I want the viewport clear color from project settings and `transparent_bg` behavior honored, so that captured frames have the expected background and alpha.
15. As a game developer, I want root and `SubViewport` offscreen render targets with configurable sizes and update modes, so that offscreen scenes can be rendered independently of the window.
16. As a game developer, I want to capture any supported viewport to PNG, so that I can inspect or compare an exact rendered frame.
17. As a game developer, I want image resources (`Image`, `Texture2D`, `ImageTexture`, `CompressedTexture2D`) to load from PNG, JPEG, BMP, and static WebP and expose properties/methods through reflection, so that scenes can build and update textures.
18. As a game developer, I want malformed, oversized, or unsupported images rejected without partial resources, so that bad assets produce diagnostics instead of crashes.
19. As a game developer, I want uncompressed Godot binary `.res` and `.scn` resources loaded transactionally for the supported surface, so that binary scenes and resources run alongside text ones.
20. As a game developer, I want binary external resources, subresources, UIDs, property overrides, owners, groups, and stored connections resolved with the same semantics as text resources.
21. As a game developer, I want compressed, encrypted, scripted, unknown-flag, newer-version, or unknown-class binary resources rejected with distinct diagnostics, so that unsupported binary content fails before partial exposure.
22. As a game developer, I want source PNG/JPEG/BMP/static-WebP images and WAV/FLAC audio imported into Bloodot's isolated cache, so that I can run projects from their source assets without Godot's editor import cache.
23. As a game developer, I want relevant `.import` sidecar parameters honored where supported and unsupported output-affecting parameters rejected explicitly, so that imports cannot silently differ from Godot.
24. As a game developer, I want import cache entries keyed by source content, importer version, runtime version, and normalized import options, written atomically, recovered when corrupt, and isolated across concurrent runs, so that imports are deterministic and project-safe.
25. As a game developer, I want the project tree left byte-for-byte unchanged by cache writes, imports, captures, or rendering, so that I can switch back to upstream Godot at any time.
26. As a game developer, I want keyboard and mouse key/button/motion input delivered to a windowed run with normalized trace events, so that interactive input is observable without scripts.
27. As a game developer, I want `Input` state queries and project-defined `InputMap` actions to update in Godot order, so that input state and just-pressed/just-released transitions match the engine.
28. As a conformance author, I want deterministic input injection in scenarios, so that input ordering and state transitions can be compared against Godot without a real input device.
29. As a game developer, I want `AudioStreamWAV` and `AudioStreamFLAC` resources loaded with sample-rate, stereo, loop, and format properties exposed through reflection, so that audio assets are inspectable and playable.
30. As a game developer, I want `AudioStreamPlayer` play, stop, seek, autoplay, stream pause, volume, pitch, bus routing, playback position, and `finished` signaling, so that simple Godot audio scenes behave correctly.
31. As a game developer, I want audio mixed deterministically at the project's mix rate with exactly the same per-frame sample budget as Godot's PNG+WAV movie writer, so that fixed-frame audio is repeatable and comparable.
32. As a game developer, I want Master and named audio buses with volume, mute, and solo controls from a text bus layout, so that basic mixing hierarchy works.
33. As a game developer, I want audio to keep running from frame-clocked mixing in headless mode and also play through the host audio device when windowed, so that simulation never depends on device timing.
34. As a game developer, I want audio playback position and `finished` signal timing to follow the deterministic frame clock, so that audio events align with timers and process phases.
35. As a conformance author, I want audio captures written as canonical WAV files, so that mixer output can be compared sample-by-sample against oracle captures.
36. As a game developer, I want `--write-movie <base>.png` to write numbered PNG frames and a WAV track from the root viewport, so that I can record a deterministic run the same way Godot's PNG+WAV movie writer does.
37. As a conformance author, I want scenario capture actions for frames and audio that emit normalized trace metadata and write sidecar files to an isolated capture directory, so that captures are tied to exact scenario steps.
38. As a conformance author, I want frame captures compared to golden PNGs with declared exact or tolerance-based image diffs and detailed mismatch reports, so that rendering differences are reviewable.
39. As a conformance author, I want audio captures compared to golden WAVs with declared sample tolerances, so that mixer parity is reviewable.
40. As a conformance author, I want the pinned Godot oracle driver extended with the same capture actions and a fixed-fps PNG+WAV movie capture profile, so that presentation goldens come from real Godot behavior.
41. As a CI maintainer, I want normal tests to stay offline and display-free while checking checked-in capture goldens, so that tier-one CI does not require a window server or Godot binary.
42. As a CI maintainer, I want explicit oracle capture regeneration and verification to require the pinned Godot binary and a display-capable capture session, with clear failure when unavailable, so that capture goldens are never fabricated or silently skipped.
43. As a game developer, I want repeated headless and windowed software renders of the same fixed-fps scenario to produce identical trace lines and identical capture bytes, so that presentation is deterministic.
44. As a game developer, I want seeded randomness and fixed timestep to remain the only clocks for simulation, rendering, and audio, so that wall-clock and thread scheduling cannot change results.
45. As a game developer, I want new presentation classes, methods, properties, signals, formats, and flags listed in the generated capability report with linked scenario/golden evidence, so that supported surface remains discoverable.
46. As a game developer, I want calls to unsupported presentation members or classes to keep failing with stable `scenario.*`/`resource.*` diagnostics, so that partial presentation support never masquerades as compatibility.
47. As a game developer, I want binary resource loading, import, image/audio decode, display setup, capture writing, and cache failures to use stable diagnostics and the documented exit-status classes, so that CI can distinguish project errors, CLI errors, and unsupported features.
48. As a game developer, I want failed binary/import/presentation loads to leave no partial tree, resource, cache entry, or output file reported as success, so that failures are transactional.
49. As a game developer, I want texture, image, audio stream, player, viewport, window, and GPU resources released with their owners and invalidated cleanly, so that freeing objects cannot observe stale presentation state.
50. As a game developer, I want window resizing and root viewport size changes to resize the rendered surface and capture dimensions consistently, so that stretch and capture behavior remain coherent.
51. As a game developer, I want mouse coordinates normalized through the viewport/window transform so that hover/press positions reported by `Input` match the visible 2D content.
52. As a game developer, I want `DisplayServer`/`Window` minimal introspection and control for window size, title, mode, focus, and screen metadata, so that projects and scenarios can observe window state.
53. As a game developer, I want capture and trace output paths validated outside the project directory, with atomic file writes, so that a failing capture cannot corrupt a project or leave partial output.
54. As a game developer, I want large image/audio inputs bounded by explicit pixel/sample limits with deterministic diagnostics, so that untrusted assets cannot exhaust memory or hang the runtime.
55. As a game developer, I want windowed runs to show the same frames that headless captures produce for the same scenario and frame number, so that what I see matches what CI verifies.
56. As a conformance author, I want image/audio capture sidecars recorded in provenance with oracle commit/version, capture profile, generator, license, and BLAKE3 digest, so that derived presentation evidence is auditable.
57. As a game developer, I want the documentation to explain supported window/display flags, rendering semantics, binary/import formats, audio timing, scenario actions, trace events, diagnostics, exit statuses, and capture/golden workflow.
58. As a game developer, I want tier-one gates on macOS arm64 and Linux x64 to run check, lint, tests, release builds, and offline conformance including capture cases, with windowed backend contract tests that need no display server.
59. As a CI maintainer, I want an optional real-display smoke check on available hosts, so that window creation, present, and input polling are exercised without making headless CI flaky.
60. As a maintainer, I want capture goldens and fixtures to be original or MIT-attributed with recorded provenance, so that redistribution remains compliant.
61. As a maintainer, I want Stage 2 to leave the Stage 1 conformance seam as the single primary seam, extending it rather than adding a parallel presentation test harness.
62. As a game developer, I want the same project to remain runnable unchanged by the pinned upstream Godot binary, so that Stage 2 preserves rollback safety.

## Implementation Decisions

### Baseline, deterministic clock, and capture profile

- The pinned Godot commit (`b729a56c89`), Godot `4.9.dev`, pinned Blood toolchain (`0.0.23`), and workspace baselines do not change in Stage 2. Upgrading either pin remains a separate reviewed change.
- Simulation, rendering, and audio mixing are all ticked by the existing fixed-frame runtime services. Stage 2 adds no wall-clock dependence, no background simulation thread, and no device-timing feedback into engine state.
- One frame performs the existing lifecycle/process/deferred/free phases in their Stage 1 order, then produces the frame's render output and mixes the frame's audio block before the frame boundary completes. Timers, signals, input state transitions, audio playback position, and captures therefore observe one deterministic frame sequence.
- The canonical conformance renderer is a deterministic RGBA8 software rasterizer in a pure Blood presentation module. Window presentation uploads the same canonical frame to the host/GPU surface; headless and windowed runs therefore share pixels. GPU-accelerated 2D rasterization is not required and cannot change canonical output.
- The audio mix rate comes from project setting `audio/driver/mix_rate` (default 44100). Each frame mixes exactly `mix_rate / fixed_fps` sample frames using integer division, matching Godot's PNG+WAV movie writer frame budget. Captures are canonical 32-bit PCM stereo WAV files.
- Capture goldens use Godot's `--write-movie <base>.png` PNG+WAV profile: fixed fps, fixed window/viewport resolution, stereo mix rate, frame-numbered PNG files, and a matching WAV. The capture profile metadata recorded with a golden includes resolution, fixed fps, mix rate, oracle display/renderer identity, and tolerance policy.
- Pinned Godot's headless display driver is a dummy renderer that cannot produce frames. Structural Stage 1 scenarios continue to run under headless oracle mode; capture scenarios require a display-capable Godot session during explicit oracle regeneration/verification. Normal tests and tier-one CI use checked-in capture goldens and never require the oracle or a display server.

### Package boundaries

- `bloodot.core` remains pure Blood with no host capabilities or FFI. It owns Godot values, object identity/lifetime, `Callable`, signals, resource handles, and any new built-in value/resource identities needed by presentation; image/audio/texture objects remain engine-owned `Resource`/`RefCounted` handles, not Blood shared references.
- `bloodot.formats` remains pure Blood and owns binary Variant/resource decoding for uncompressed `RSRC` `.res`/`.scn` files, `.import` sidecar parsing, UID/dependency resolution, and transactional binary resource loading rules. Image/audio source decoding may use the pinned pure Blood `image`, `audio`, and `flac` packages behind format adapters; unsupported or malformed inputs yield format errors rather than traps.
- A new pure presentation module owns the scene-to-draw-list conversion, camera/layer/viewport transforms, software rasterization, image blending/sampling, audio mixing graph, and canonical frame/audio buffer types. It has no filesystem, window, GPU, or audio-device capabilities so it can run identically under headless tests and windowed hosts.
- `bloodot.scene` remains pure Blood and owns the supported presentation scene model: viewport/window state, 2D canvas items, `Sprite2D`, `Camera2D`, `CanvasLayer`, `SubViewport`, image/texture resources, audio streams/players/buses, `Input`/`InputMap` state, and presentation ordering integrated into `SceneTree` frame processing. It exposes observable state through the same ClassDB reflection path as Stage 1.
- `bloodot.runtime` composes the engine and owns all host boundaries: display/window/input polling through Blood's desktop/UI package, presentation through Blood's GPU package where supported, audio device output through a runtime audio adapter, image/audio capture file writing, import cache management, CLI parsing, diagnostics, and host filesystem paths. Any unavoidable platform FFI for audio/display output stays confined to this package.
- `bloodot.conformance` remains the test-only package. It extends the scenario runner, oracle driver, golden loader/comparator, provenance generator, and explicit oracle capture jobs; it does not import oracle-only logic into runtime packages.
- Existing pinned Blood packages (`ui`, `gpu`, `audio`, `flac`, `image`, and related pure codecs) are reused instead of forked or vendored. Only the contracts actually used in Stage 2 are added; no empty abstraction for later stages.

### Window, display, and viewport contract

- A `run` invocation without `--headless` opens one main window using project display settings and optional CLI overrides; `--headless` uses no display server but still supports canonical offscreen rendering, viewport capture, and audio capture. Scenario runs remain offscreen and display-server-independent; windowed presentation is a `run` mode.
- Supported project settings are the display/window size, window override size, mode, resizable, borderless, always-on-top, stretch mode/aspect/scale, default clear color, default canvas texture filter/repeat, audio mix rate, and default bus layout. Unknown or unsupported presentation settings fail explicitly when they would alter observable output.
- Supported window controls include title, size, position, windowed/fullscreen/maximized/borderless/always-on-top modes, resizable state, visibility/focus state, and close/quit requests. Multi-window, embedded OS subwindows, transparent windows, menus, IME, clipboard, drag-and-drop, screen sharing, accessibility, and window icons are not part of Stage 2.
- The root viewport's visible size, stretch transform, clear color, transparent background, texture filter/repeat defaults, and optional pixel snapping are explicit viewport state. Resizing the window updates the root viewport and capture size consistently; stretch mapping handles aspect modes without wall-clock dependence.
- `SubViewport` provides an offscreen render target with explicit size, transparent background, update mode (always/once/disabled), and children/camera rendered into its own surface. Viewports expose capture of the current frame. Cross-viewport texture display and nested viewport composition are supported only where the supported surface manifest claims them; unsupported combinations fail explicitly.
- The renderer draws canvases in Godot's 2D order: canvas layers by layer, root canvas and layer transforms, tree ordering with `z_index`/`z_as_relative`/`show_behind_parent`, then `y_sort_enabled` and clipping where claimed. The exact subtle ordering is locked by oracle scenarios rather than prose assumptions.
- `Sprite2D` renders the selected texture frame/region as a textured quad using Godot's centered/offset/flip/frame-grid/region rules. `CanvasItem` modulate stacks multiplicatively through ancestors and combines with `self_modulate`; texture sampling honors inherited filter/repeat modes; alpha blending produces canonical RGBA8 pixels.
- The default renderer supports the supported-class surface listed in the manifest; in particular Stage 2 does not claim arbitrary `CanvasItem` custom draw commands, custom materials/shaders, 2D lighting, particles, tilemaps, or UI control rendering. Those remain explicit unsupported surface.

### Input and window events

- Input vocabulary is keyboard and mouse only: key press/release (including keycode/physical keycode and modifier state), mouse button press/release, mouse motion, and window focus/close transitions. Gamepad, touch, IME, tablet, and action-event text input are deferred.
- Host input is queued and processed at the deterministic input point of the frame before process callbacks. Scenario input injection uses the same queue/path, so ordering and state transitions match a real host event.
- `Input` exposes pressed-state and just-pressed/just-released queries, mouse position/velocity, action strength/pressed queries, and pointer capture/coordinate mapping through the active window/viewport. Just states clear at the frame boundary.
- `InputMap` loads project-defined action names and key/mouse bindings from `project.godot` defaults and settings, including deadzone handling for analog-like strengths where applicable. Unsupported event types in the input map fail explicitly when loaded.
- Trace events normalize input into stable JSON fields (event kind, frame, key/button/action identifiers, pressed state, modifiers, coordinates) with no host-specific scan codes or addresses. Mouse coordinates are reported in viewport coordinates according to the active stretch transform.

### Image, texture, and audio resources

- Supported image source codecs are static PNG, JPEG, BMP, and WebP through the Blood image package. Decoded images normalize to well-defined pixel formats with alpha; unsupported/animated/malformed codecs fail with stable diagnostics and pixel/size caps prevent resource exhaustion.
- `Image` supports construction from dimensions/data, pixel format queries/conversions needed by textures, pixel get/set/clear/fill/copy/diff operations claimed by the manifest, and PNG encoding/decoding where claimed. `Texture2D`, `ImageTexture`, and imported/compressed texture resources expose dimensions, filter/repeat hints, and image access needed for rendering and reflection.
- `ImageTexture.create_from_image`, `update`, and the claimed `Texture2D` methods behave like Godot's; texture objects retain/release through the engine resource store and do not expose raw Blood buffers.
- Supported audio source codecs are WAV (PCM/float formats supported by the Blood audio package) and FLAC through the Blood FLAC package. OGG Vorbis, MP3, ADPCM, and other imported audio containers are rejected explicitly until later stages.
- `AudioStreamWAV` and `AudioStreamFLAC` expose duration, sample rate, channels, loop mode/begin/end, and format/data properties through reflection where claimed. `AudioStreamPlayer` exposes stream, volume_db/volume_linear, pitch_scale, playing, autoplay, stream_paused, bus, max_polyphony, playback position, play/stop/seek, and the `finished` signal.
- Audio mixing is a pure deterministic graph: players produce stereo samples using declared volume/pitch/loop/fade rules, route through named buses with mute/solo/volume, sum into Master, and emit an exact frame block. Playback position advances from consumed mix samples, and `finished` emits on the frame boundary where playback completes.
- Text `AudioBusLayout` resources load Master plus named buses with bus send/volume/mute/solo/bypass properties. Audio effects, send/return graphs beyond direct bus sends, and real-time DSP effects are not part of Stage 2 and fail explicitly if loaded/requested.
- Headless runs use a dummy audio sink and can capture the exact mixed stream. Windowed runs buffer mixed blocks to the host audio device asynchronously; dropped/late device blocks never feed back into the deterministic engine state or captures.

### Binary resources and asset import

- Uncompressed binary Godot resources (`RSRC` `.res`/`.scn`) at the pinned Godot 4.9 format version are readable for the Stage 2 supported classes and Variant types. The reader supports external/subresource tables, string tables, UIDs, node/property/connection data, owner/groups/unique names, and integer/float real_t flag variants compatible with the pinned engine.
- Binary loading is transactional and shares dependency, UID, cycle, class/property validation, and resource identity behavior with text loading. Missing dependencies, malformed variants, duplicate IDs, bad references, and class/property mismatches leave no staged objects cached.
- Compressed/encrypted `RSCC` containers, script-class flags, embedded scripts, newer format versions, unknown flags, binary Variant types outside the supported set, and unsupported classes fail with distinct stable diagnostics rather than partial loads.
- Binary resource writers are out of scope. Godot's editor cache artifacts and binary imported `.ctex`/`.sample` formats are not read or written.
- Asset import treats source project files as read-only input. `.import` sidecars may supply supported import parameters; the importer re-imports the source asset directly into Bloodot's own cache rather than consuming Godot's `.godot/imported` files. Output-affecting sidecar options that are unsupported fail explicitly with an import diagnostic.
- Import artifacts are deterministic, content-addressed cache entries keyed by source content hash, importer identity/version, runtime version, and normalized import options. Writes use sibling temp files and atomic rename; corrupt, truncated, tampered, or version-mismatched entries are discarded and rebuilt. Concurrent runs with distinct cache directories are isolated; project and user-data paths follow the existing Stage 1 mapping.
- Supported image import produces canonical decode-ready texture data and optional mip levels as claimed. Supported audio import produces canonical decoded PCM/metadata. Import option normalization is stable and included in provenance/capability evidence.

### CLI, capture, trace, and conformance seam

- `run` supports headless and windowed presentation modes. Supported display/render/audio flags and values are documented in the CLI contract; window mode/resolution/position overrides, `--rendering-driver software`, and `--audio-driver dummy|system` are explicit choices. Unsupported display/window/renderer/audio options and driver names continue to fail with unsupported-feature diagnostics and exit status 3.
- `run` additionally supports Godot-compatible `--write-movie <base>.png` deterministic frame+audio recording: fixed fps, numbered PNG frames, and a WAV track from the root viewport. Unsupported movie file extensions/containers fail explicitly.
- Scenario vocabulary remains additive within schema 1: existing steps keep their behavior. New actions cover deterministic input injection, viewport/root frame capture, and audio capture. Capture actions accept a scenario-local name (and optional viewport target for frames), write canonical PNG/WAV sidecars when a capture directory is supplied, and emit normalized trace events.
- Trace schema remains additive within `v:1`: existing events/field order stay stable, and new events cover normalized input events and frame/audio capture metadata (name, frame, target, image dimensions/format or audio sample rate/channels/sample count/format). Trace capture events deliberately exclude raw pixel/sample digests so tolerance-compared captures still match trace lines; determinism tests verify repeated-run sidecar digests separately.
- Golden documents keep schema 1 and optionally record capture entries referring to sidecar PNG/WAV files plus comparison policy (exact or tolerance metrics), sidecar BLAKE3, and capture profile. Offline tests validate that every capture trace event has a golden sidecar, compare images/audio with the declared policy, and fail with dimensions/mismatch summaries.
- Image comparison decodes both sides to canonical RGBA8 and reports dimensions, per-channel max delta, mismatched pixel count/ratio, and dirty rectangle. Exact policy requires byte/pixel equality; tolerance policy uses declared per-channel and fraction limits. Audio comparison decodes both sides to canonical stereo float samples and reports sample count/rate/channels mismatches, max absolute delta, and over-tolerance sample count/ratio.
- Oracle driver extends the same scenario contract with input injection and capture actions. Frame/audio captures are written through Godot's PNG+WAV movie-writer capture profile or equivalent fixed-fps public capture path, with oracle capture files checked into golden sidecars during explicit `--oracle` regeneration. Oracle verification compares oracle recapture against checked-in captures using the same policies and requires a display-capable capture session when capture cases are selected.
- Capture directories and trace/movie paths are validated outside the project tree; writes are atomic and failures report `capture.*`/`io.*` diagnostics without leaving a successful partial run.
- Provenance records every capture sidecar and presentation fixture as original or derived with upstream commit/version, generator, capture profile, license, and digest. The existing class-style manifest, capability report, and generated surface evidence extend to all new supported classes/members/built-ins/formats/flags; every supported member has scenario/golden or metadata evidence.

### Diagnostics and exit status

- Exit status classes remain: success (0), project/runtime failure (1), CLI/scenario configuration failure (2), unsupported feature request (3).
- New stable diagnostics cover display/window configuration, unsupported driver/renderer/audio options, image/audio decode and limit failures, binary resource format/flag/class failures, import parse/option/cache failures, capture path/write/diff failures, and presentation surface failures. Existing diagnostic codes and project/VFS/cache behavior remain valid.
- A malformed or unsupported asset/resource/import must fail before exposing partial content or overwriting cache entries; an internal invariant failure may trap as in Stage 1.

## Testing Decisions

A good test observes external engine behavior: public API values, traces, exit statuses, diagnostics, capture pixels/audio, cache/project files, and repeated-run determinism. It must not assert private layout, parser node shapes, rasterizer helper names, or incidental log wording. Stable diagnostic codes and documented trace/capture fields are acceptable contracts.

- **Primary seam: extended scenario conformance.** All presentation behavior is driven through the existing declarative scenario contract and golden trace, extended with input injection and frame/audio capture actions. Both Bloodot and the pinned Godot oracle driver execute the same scenarios; checked-in traces and capture sidecars are the contract. No parallel rendering/audio test harness is introduced for behavior that the scenario seam can cover.
- **Presentation scenarios.** Fixtures cover window/viewport configuration, Sprite2D transforms/frames/regions, CanvasItem modulate/visibility/z-order/top-level/filter/repeat, Camera2D zoom/offset/anchor, CanvasLayer ordering, SubViewport rendering/capture, project stretch/clear color, and capture determinism. Scenarios include both exact-pixel cases and declared-tolerance cases where filtering/blending requires it.
- **Input scenarios.** Deterministic input injection scenarios cover key/mouse transitions, just states, InputMap actions, viewport/stretch coordinate mapping, event ordering relative to process callbacks, and normalized trace fields, compared against the oracle.
- **Audio scenarios.** WAV/FLAC stream loading and player/bus behavior are covered through public properties, methods, playback position, `finished` timing, and canonical WAV captures. Comparison checks frame sample budgets, channel/sample-rate metadata, and declared PCM tolerance; silent/pass-through cases use exact comparison where possible.
- **Binary/import scenarios and codec tests.** Binary `.res`/`.scn` fixtures exercise supported classes, external/subresources, UIDs, overrides, connections, ownership, and malformed/unsupported variants. `.import` and source asset fixtures exercise cache hit/rebuild/corruption/isolation and project immutability. Direct pure-codec tests cover malformed/truncated binary variants, bad tables/refs, unknown flags/types, image/audio limits, `.import` parsing, and atomic cache recovery because the scenario seam cannot isolate every failure mode.
- **Software renderer and mixer tests.** Pure presentation-module tests cover deterministic geometry/blending/sampling primitives, coordinate/stretch math, and audio block budgeting where asserting through public scenarios would be indirect; behavior-level ordering and API semantics remain scenario-tested.
- **Oracle capture and versioning.** Explicit oracle regeneration uses pinned Godot with the PNG+WAV movie capture profile and records capture profile/tolerance provenance. Normal `blood test` remains offline and display-free, comparing checked-in goldens/capture sidecars and fixture hashes. Oracle verification requires the pinned version and fails clearly when a capture session is unavailable.
- **Determinism and isolation.** Fixed-frame traces/captures must be byte-identical across repeated runs; capture directories/cache/temp runs are isolated; project tree hashes are unchanged before/after runs; no test sleeps on wall-clock time.
- **CLI and filesystem behavior.** Tests assert headless vs windowed configuration parsing, supported/unsupported display and driver options, `--write-movie` validation/output naming, capture path rejection inside project/`res://`/`user://`, read-only project behavior, atomic capture/cache writes, cache recovery, and repeated-run idempotence.
- **Class surface contract.** The generated ClassDB manifest check and supported-surface evidence rule extend to Stage 2 classes/members/signals/enums/formats/flags. Every claimed member has linked scenario/golden/capture or metadata evidence; unsupported members stay explicitly listed and produce stable failures.
- **Tier-one gates.** macOS arm64 and Linux x64 run `blood check`, `blood lint`, `blood test`, release builds, and offline release conformance including capture cases. Window/display and audio-device adapters have headless contract tests; a real-display smoke run is optional where a display server is available and does not gate headless CI.
- **Prior art.** Extends the Stage 1 scenario/golden/provenance harness; uses Blood's `image` diff/reporting and offline audio verification patterns; relies on Godot's PNG+WAV movie-writer fixed-frame capture behavior as the oracle profile.

## Out of Scope

- GDScript parsing/analysis/compilation/execution, scripted nodes/methods, autoloads, tool scripts, script hot reload, and editor language servers.
- Physics 2D/3D, navigation, animation trees/players, tilemaps, particles, 3D rendering, cameras/lighting beyond basic 2D `Camera2D`, 2D lights/occluders, skeletal animation, and gameplay modules.
- UI controls/themes/fonts/text rendering, `Control` layout/styling, input text/IME/clipboard/drag-and-drop, accessibility trees, and multi-window/embedded OS subwindow management.
- Custom Godot canvas shaders/materials, shader compilation, GPU-accelerated 2D rasterization parity, HDR 2D, MSAA, texture compression formats (S3TC/ETC/ASTC), and GPU-driver-specific rendering guarantees.
- Audio effects/DSP buses (reverb, compressor, equalizer), spatial/3D audio, OGG/MP3/ADPCM codecs, streaming/network audio, microphone capture, and audio device hotplug/selection UI.
- Binary resource writing, compressed/encrypted `RSCC`, embedded scripts, Godot's `.godot/imported` binary artifact compatibility, Godot's editor import pipeline, fonts/SVG/video import, animated image/WebP support, and asset export.
- Full Godot movie containers (AVI/Ogg Theora), video recording beyond PNG+WAV frames, streaming playback, and real-time performance parity.
- The Godot editor, project manager, debugger, profiler, asset library, export system, export templates, GDExtension ABI, C#/.NET module, networking/multiplayer, and platforms beyond macOS arm64 and Linux x64.
- Modifying the upstream Godot or Blood repositories, linking upstream C++ into Bloodot, or replacing Godot's third-party libraries.
- Guaranteeing bug-for-bug compatibility with unsupported features or undocumented internal implementation details.

## Further Notes

- **Stage context.** This is the second gated slice from the Stage 1 roadmap: presentation (display, windowing, input, 2D rendering, viewport capture, audio, binary resources/import, and extended oracle capture comparisons). Stage 3 scripting, Stage 4 gameplay/3D, and Stage 5 authoring/delivery remain separate specs.
- **Capture profile rationale.** Godot's PNG+WAV movie writer (`--write-movie <base>.png`) runs fixed-fps frames, grabs the main viewport texture, and mixes `mix_rate / fps` audio frames per frame into WAV. Using that public path gives Stage 2 a deterministic, frame-aligned oracle for both pixels and audio; headless Godot's dummy renderer cannot capture frames, so capture oracle jobs need a display-capable session.
- **Supported surface is live.** The supported-class/member manifest and capability report remain the source of truth; do not freeze prose lists of methods when the generated manifest can carry them. Stage 2 adds presentation flags to the capability report and links every new surface entry to evidence.
- **Risks and mitigations.** Pixel parity across filtering/blending and audio parity across float mixing are the highest-divergence areas; mitigate with deterministic software renderer/offline mixer as the conformance target, oracle capture tolerance metadata, pure codec/renderer tests, and explicit unsupported failures. Binary resource parsing complexity is mitigated with transactional decoding and malformed corpora. Display/audio device flakiness is isolated in runtime adapters and never feeds simulation state.
- **Rollback.** Fixtures remain standard Godot projects; Bloodot never modifies project files. The same project can be run in the pinned upstream Godot binary, and Bloodot capture/cache outputs live outside the project tree.
- **Licensing.** New capture sidecars and any fixtures are original or carry recorded MIT-compatible attribution; presentation-related captures derived from pinned Godot are recorded in the provenance manifest with generator, commit, version, capture profile, license, and digest.
