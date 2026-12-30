# Bloodot Stage 4: Godot 4.9 Gameplay and 3D Core in Blood

Status: ready-for-agent

## Problem Statement

Stages 1 through 3 give Bloodot a deterministic headless and windowed runtime for scriptless and scripted Godot 4.9 2D projects: scene trees, values and resources, `Node2D` presentation, audio, input, GDScript, script attachment, autoloads, and oracle-backed conformance. A typical Godot project still cannot run in Bloodot once its gameplay depends on physics bodies, navigation, animation playback, tilemaps, UI controls, text and fonts, particles, 3D nodes and rendering, materials and shaders, or glTF assets. Those systems are also where Godot's most observable, most coupled, and least forgiving behavior lives: fixed-step authoring and ordering, collision shapes and queries, animation sampling and callbacks, UI layout and focus, text metrics, particle emission, camera projection, lighting and depth, shader evaluation, and import-time asset conversion.

Implementing these systems as loose approximations would break Bloodot's core guarantees. Physics, animation, particles, and 3D presentation are easy to turn into wall-clock-, GPU-driver-, float-order-, or thread-dependent behavior. UI and text are easy to turn into host-font- or platform-dependent behavior. Shaders and glTF are easy to turn into silent partial success where a project appears to load but renders or behaves differently. Stage 4 must make gameplay and 3D observable, repeatable, bounded, and conformance-tested against the pinned Godot oracle while preserving the read-only project directory, explicit unsupported diagnostics, pure package boundaries, and the existing scenario/trace/golden contract.

## Solution

Add the Stage 4 gameplay and 3D slice to Bloodot:

- Deterministic fixed-step 2D and 3D physics: bodies, shapes, areas, collision layers and masks, character movement, queries and ray/shape casts, collision signals, joints where supported, and the public physics/direct-space APIs needed by ordinary scripted gameplay.
- Deterministic 2D and 3D navigation: navigation maps, regions, agents, obstacles, path queries, supported navmesh/grid data and baking, and synchronous map updates with bounded pathfinding and avoidance.
- Animation resources and runtime: `Animation`, `AnimationLibrary`, `AnimationPlayer`, `AnimationTree` blend/state-tree subset, value/transform/method/callback tracks, loops, seeking, blending, deterministic per-frame sampling, and animation signals.
- TileMaps and gameplay utility nodes: `TileSet`/atlas sources, `TileMapLayer` tiles and layers, tile data for rendering/physics/navigation, curves/paths, ray/shape casts, spring arms, remote transforms, 2D lights/occluders, and the supported ordinary gameplay nodes.
- UI controls, themes, and text/fonts: `Control` anchors/offsets/containers, focus and GUI input routing, supported widgets, `Theme`/styleboxes, deterministic font loading, glyph metrics and horizontal shaping, canonical glyph rasterization, and bounded text layout.
- Deterministic 2D and 3D particles: `CPUParticles*`/`GPUParticles*` supported emission shapes and process materials backed by a seeded deterministic particle simulation with canonical capture behavior.
- 3D scene and rendering core: `Node3D`, cameras, meshes, materials, lights, environments, render targets, culling/depth/transparency ordering, a deterministic reference 3D rasterizer for canonical captures, and windowed presentation through the existing runtime presentation seam.
- Godot Shading Language: parser, analyzer, compiler, and deterministic reference evaluator for the supported `canvas_item`, `spatial`, and `sky` shader subset, uniforms/varyings/built-ins, `ShaderMaterial` parameters, and explicit unsupported-shader diagnostics.
- glTF 2.0 import into Bloodot's isolated cache: node hierarchy, meshes, materials, textures, cameras, lights, supported skinning/skeletons, and animation clips, with transactional validation, provenance, and explicit rejection of unsupported extensions and formats.
- Script-facing access to every new class, property, method, signal, enum, and value type through the shared native binding layer and GDScript host, generated ClassDB/extension-API metadata and supported-surface evidence, additive scenario/trace/capture actions for all new domains, and pinned-oracle conformance including renderable capture comparisons.
- Stable diagnostics, deterministic limits, documentation, provenance, and macOS arm64 + Linux x64 tier-one gates. Existing Stage 1/2/3 projects, scenarios, traces, captures, package boundaries, and gates remain valid, and the project tree remains byte-for-byte unchanged.

## User Stories

1. As a game developer, I want to run a typical scripted Godot 4.9 3D project in Bloodot, so that gameplay, physics, cameras, lighting, materials, and animation execute without upstream Godot.
2. As a game developer, I want to run a 2D project with physics bodies, collisions, areas, and navigation, so that ordinary 2D gameplay does not require manual collision math in scripts.
3. As an engine contributor, I want all Stage 4 subsystems driven by the existing fixed-frame clock, so that repeated runs remain deterministic and capture-aligned.
4. As a game developer, I want 2D physics bodies such as `StaticBody2D`, `RigidBody2D`, `CharacterBody2D`, and `Area2D`, so that standard Godot 2D gameplay nodes behave like Godot.
5. As a game developer, I want 3D physics bodies such as `StaticBody3D`, `RigidBody3D`, `CharacterBody3D`, and `Area3D`, so that standard Godot 3D gameplay nodes behave like Godot.
6. As a game developer, I want supported 2D and 3D collision shapes, shape resources, layers, and masks, so that collision filtering and overlap detection are configured through normal Godot properties.
7. As a game developer, I want collision, body-entered, body-exited, area-entered, and area-exited signals to fire in deterministic order, so that gameplay reacts to physics consistently with Godot.
8. As a game developer, I want `move_and_collide` and `move_and_slide` behavior for 2D and 3D character bodies, including slide, floor, wall, ceiling, and platform interactions where supported, so that character controllers work through public APIs.
9. As a game developer, I want physics raycasts, shape casts, point queries, and direct-space queries, so that line-of-sight, ground checks, and interaction tests use Godot's physics surface.
10. As a game developer, I want physics layers, masks, gravity, damping, gravity scale, motion mode, lock rotation, and continuous-collision settings supported where declared, so that body behavior is configurable without magic constants.
11. As a game developer, I want supported physics joints and constraints, so that hinged, pinned, and spring-like gameplay mechanisms can be built from normal Godot nodes and resources.
12. As a game developer, I want physics stepping to follow the project's physics tick rate and the scene tree's physics phase, so that `_physics_process`, physics timers, and physics simulation stay aligned.
13. As a conformance author, I want deterministic physics ordering and solver behavior for the supported surface, so that structural traces and capture sidecars repeat identically.
14. As a game developer, I want `NavigationRegion2D`/`NavigationRegion3D`, `NavigationAgent2D`/`NavigationAgent3D`, and navigation obstacles, so that agents can path across authored navigation data.
15. As a game developer, I want navigation maps, regions, layers, path queries, target positions, arrival, and path-changed signals, so that navigation behaves through the public navigation surface.
16. As a game developer, I want supported navigation meshes and grid-like navigation data to load and update deterministically, so that navigation does not depend on editor-only baking.
17. As a game developer, I want bounded, deterministic pathfinding and obstacle avoidance for agents, so that navigation tests produce repeatable paths rather than timing-dependent motion.
18. As a game developer, I want `Animation`, `AnimationLibrary`, and `AnimationPlayer` resources, so that authored value, transform, method, and callback tracks play on scene nodes.
19. As a game developer, I want animation play/stop/seek/pause, speed scale, length, loop modes, ping-pong, and reverse playback, so that timeline control matches Godot.
20. As a game developer, I want animation value tracks to apply to properties, transforms, and supported value types with Godot interpolation and update ordering, so that animated scenes match expected states.
21. As a game developer, I want animation method and callback tracks, animation start/finished signals, and deterministic sampling at fixed frames, so that gameplay events line up with animation playback.
22. As a game developer, I want a supported `AnimationTree` blend/state-machine subset, so that simple locomotion, blending, and state transitions can be authored and sampled deterministically.
23. As a game developer, I want `TileSet` and atlas sources with supported tile sizes, regions, alternatives, and tile data, so that tile-based levels can be authored as normal Godot resources.
24. As a game developer, I want `TileMapLayer` layers, cells, transforms, visibility, modulation, physics, and navigation data, so that tile maps render, collide, and navigate through public APIs.
25. As a game developer, I want supported tile-map rendering integrated with `Node2D` draw order and cameras, so that tile layers compose with the existing 2D presentation pipeline.
26. As a game developer, I want `Control` nodes with anchors, offsets, margins, minimum sizes, grow directions, layout containers, and viewport resize reflow, so that UI layouts match Godot.
27. As a game developer, I want supported containers and widgets such as panels, boxes, margins, labels, buttons, and text input controls, so that ordinary menus and HUDs can be built.
28. As a game developer, I want `Theme`, styleboxes, font overrides, colors, and theme type variations, so that UI styling resolves through the same inheritance and fallback rules as Godot.
29. As a game developer, I want mouse, keyboard, focus, hover, press, and GUI input propagation through controls, so that UI interaction follows Godot's control tree and focus rules.
30. As a game developer, I want control layout, focus changes, and widget state to be observable through script callbacks and signals, so that scripted menus respond consistently.
31. As a game developer, I want supported font resources, bitmap/static font glyph data, glyph metrics, kerning, and fallback behavior, so that text renders with deterministic metrics across hosts.
32. As a game developer, I want text layout for supported labels and controls, including alignment, wrapping, clipping, line spacing, and overrun behavior where supported, so that text layout is reproducible.
33. As a game developer, I want canonical glyph rasterization into registered atlases and viewport captures, so that text rendering can be compared against the oracle.
34. As a game developer, I want unsupported complex shaping, ligatures, bidirectional text, emoji, and font features rejected explicitly, so that text never silently renders differently.
35. As a game developer, I want `CPUParticles2D`/`CPUParticles3D` and `GPUParticles2D`/`GPUParticles3D` supported through a deterministic particle simulation, so that particle effects behave reproducibly.
36. As a game developer, I want particle emission shapes, process materials, lifetime, amount, explosiveness, one-shot, preprocess, randomness, color ramps, and velocity/gravity/scale curves supported where declared, so that common particle effects are authorable.
37. As a conformance author, I want particle simulation seeded and frame-clocked, so that repeated captures and structural traces are byte-identical.
38. As a game developer, I want `Node3D` hierarchy transforms, `Vector3`/`Vector3i`/`Vector4`/`Vector4i`, `Basis`, `Quaternion`, `Transform3D`, `Projection`, `AABB`, and `Plane` behavior, so that 3D math and scene transforms match Godot.
39. As a game developer, I want `Camera3D` projection, FOV, near/far clip planes, viewport fitting, current-camera selection, and frustum culling, so that 3D views frame like Godot.
40. As a game developer, I want supported primitive and array meshes with surfaces, materials, visibility ranges, and mesh resources, so that 3D geometry renders through normal Godot classes.
41. As a game developer, I want `StandardMaterial3D` and `ShaderMaterial` properties for albedo, emission, roughness, metallic, transparency, culling, depth, and textures, so that common materials render as expected.
42. As a game developer, I want `DirectionalLight3D`, `OmniLight3D`, and `SpotLight3D` with supported color, energy, attenuation, range, angle, shadows, and cull-mask behavior, so that 3D lighting is authorable.
43. As a game developer, I want `WorldEnvironment`/`Environment` support for basic background, ambient, sky, fog, and tone-mapping settings where declared, so that 3D scenes have deterministic environments.
44. As a game developer, I want 3D meshes rendered with depth testing, culling, transparency sorting, and declared lighting/shadow behavior into canonical RGBA8 captures, so that rendered frames can be compared against Godot.
45. As a game developer, I want 3D `Viewport`/`SubViewport` render targets and `ViewportTexture` display through the existing presentation seam, so that offscreen 3D scenes and UI-in-viewport composition work.
46. As a game developer, I want supported 3D rendering to present in the existing windowed runtime path while canonical captures use the deterministic reference renderer, so that live windows never affect simulation or goldens.
47. As a technical artist, I want Godot Shading Language shaders for supported `canvas_item`, `spatial`, and `sky` shader types, so that custom materials and 2D effects can be authored in standard Godot syntax.
48. As a technical artist, I want shader uniforms, textures, varyings, functions, control flow, built-ins, and supported lighting/fragment stages to compile and evaluate deterministically, so that shader output matches the reference evaluator and oracle.
49. As a technical artist, I want `ShaderMaterial` parameters, texture parameters, render priority, and next-pass behavior where supported, so that shader materials integrate with scene rendering.
50. As a technical artist, I want unsupported shader features, includes, compute/particle shader types, or built-ins to fail with stable diagnostics, so that shader compatibility is explicit.
51. As a 3D artist, I want glTF 2.0 scenes imported into Bloodot's isolated cache through normal project resource references, so that standard glTF assets load without the editor.
52. As a 3D artist, I want glTF node hierarchy, transforms, meshes, materials, textures, cameras, lights, and animation clips converted into supported Godot resources, so that imported 3D content is usable by scripts and scenes.
53. As a 3D artist, I want supported glTF skins/skeletons and skinned mesh animation to import predictably, so that simple animated characters can render and animate.
54. As a 3D artist, I want unsupported glTF extensions, compression, sparse data, or malformed buffers rejected transactionally with explicit diagnostics, so that partial imports are never exposed.
55. As a game developer, I want `.import` sidecars and source assets for glTF, fonts, textures, and other Stage 4 resources re-imported into Bloodot's cache, so that projects work without Godot editor cache artifacts.
56. As a game developer, I want text and binary scenes/resources referencing Stage 4 resource classes to load transactionally through the existing loader, so that new content uses the same identity, UID, and lifetime rules.
57. As a game developer, I want curves and paths such as `Curve2D`/`Curve3D` and `Path2D`/`Path3D`/`PathFollow2D`/`PathFollow3D`, so that authored movement and placement work through standard nodes.
58. As a game developer, I want `RayCast2D`/`RayCast3D`, `ShapeCast2D`/`ShapeCast3D`, `SpringArm3D`, `RemoteTransform2D`/`RemoteTransform3D`, and supported gameplay helper nodes, so that common scene mechanics do not require custom engine code.
59. As a game developer, I want supported 2D lighting and occlusion nodes and `CanvasModulate`, so that 2D scenes can use Godot's lighting/occlusion surface where declared.
60. As a game developer, I want freeing and queue-freeing physics bodies, animation players, controls, particle emitters, and 3D nodes to release their state and invalidate stale references cleanly, so that lifetimes remain safe.
61. As a game developer, I want scripts to access every Stage 4 class, property, method, signal, enum, and resource through the shared binding layer, so that scripting remains unified rather than adding subsystem-specific dispatch.
62. As a game developer, I want physics, animation, UI, navigation, and gameplay callbacks to integrate with existing GDScript lifecycle, signals, `await`, input, and runtime error semantics, so that scripted gameplay behaves sequentially and deterministically.
63. As a game developer, I want Stage 4 values and resource references reflected through normal Godot APIs, so that reflection, serialization, and scenario queries work uniformly.
64. As a game developer, I want unsupported gameplay/3D classes or members to fail with stable unsupported-feature diagnostics instead of silently ignoring calls, so that partial compatibility is visible.
65. As a conformance author, I want additive scenario actions for physics stepping/queries, navigation, animation sampling, tilemaps, UI input/layout, text layout, particles, 3D rendering, shader parameters, and glTF import, so that Stage 4 behavior uses the existing declarative seam.
66. As a conformance author, I want normalized trace events for physics bodies/contacts, navigation paths, animation playback, UI focus/layout, particle counts, 3D objects, shader parameters, and import results, so that structural behavior compares offline.
67. As a conformance author, I want root and `SubViewport` captures of 3D scenes, UI/text, tilemaps, particles, and shader materials written as canonical PNG sidecars with exact or declared-tolerance comparison policies, so that rendered output is testable.
68. As a conformance author, I want the pinned Godot oracle driver extended through public APIs for all new domains, including render-capable capture sessions where required, so that no private C++ hooks or tests-enabled build are required.
69. As a conformance author, I want malformed gameplay resources, invalid physics/navigation/animation data, bad shaders, and malformed glTF/font files covered by offline fixtures, so that failure paths are deterministic.
70. As a game developer, I want project settings that affect physics ticks, physics engine selection, rendering, UI scaling, and text to be honored or explicitly rejected, so that unsupported output-affecting settings never silently change behavior.
71. As a CI maintainer, I want normal `blood test` and release verification to remain offline and display-free, using checked-in scenario goldens and capture sidecars, so that tier-one CI has no Godot or display dependency.
72. As a CI maintainer, I want explicit oracle regeneration/verification to require the pinned Godot binary and report clear unavailable-oracle/capture diagnostics, so that goldens remain auditable.
73. As a CI maintainer, I want repeated runs of Stage 4 scenarios to produce byte-identical traces, captures, and diagnostic ordering with isolated caches and temporary project copies, so that nondeterminism is caught.
74. As a CI maintainer, I want macOS arm64 and Linux x64 tier-one gates to cover Stage 4 checks, lint, tests, release builds, and offline conformance, so that both target platforms remain gated.
75. As an engine contributor, I want Stage 4 subsystems to follow pure-package capability boundaries, with host FS/window/GPU/audio/process access confined to runtime/conformance adapters, so that engine behavior stays portable and testable.
76. As an engine contributor, I want deterministic limits for physics bodies/steps, mesh vertices, texture/font glyph dimensions, particle counts, navigation graph nodes, animation tracks, shader instructions, and UI/text layout, so that untrusted content cannot hang or exhaust the runtime.
77. As an engine contributor, I want generated metadata and capability reports to cover all Stage 4 classes, members, built-ins, formats, flags, and diagnostics with linked scenario/capture or baseline evidence, so that supported surface stays live and auditable.
78. As an engine contributor, I want Stage 4 fixtures derived from pinned upstream tests/material to carry MIT attribution and provenance, so that redistribution remains compliant.
79. As a maintainer, I want the same unchanged Godot project to remain runnable in pinned upstream Godot after Bloodot imports and runs it, so that rollback and mixed-version safety are preserved.
80. As a maintainer, I want Stage 4 failures to use the documented diagnostic and exit-status classes, distinguishing malformed assets, unsupported features, and runtime script errors, so that CI and users can react correctly.
81. As a maintainer, I want Stage 4 documentation to explain supported gameplay/3D workflow, resource formats, shaders, UI/text, capture policies, limits, known divergences, and out-of-scope areas, so that users can tell what is guaranteed.
82. As a maintainer, I want Stage 4 closed with a clean working tree, updated capability/provenance documentation, and recorded tier-one results, so that gameplay/3D support is a gated, reviewable increment.

## Implementation Decisions

### Baseline, scope, and package boundaries

- The pinned Godot 4.9 reference commit and Blood toolchain remain the behavioral and build baselines. Nothing from Godot's C++ build is linked into Bloodot. The pinned render-capable oracle remains the capture source; headless structural oracle runs remain available for non-capture scenarios.
- New gameplay and 3D behavior lives in pure Blood engine packages/modules with no host capabilities and no FFI, extending the existing core values, object/resource store, scene tree, native binding layer, scripting host, formats, and presentation packages. Host filesystem, window, GPU, audio, and environment access remains confined to runtime adapters; only explicit oracle jobs use process capability in conformance.
- Stage 4 must reuse the shared native binding layer for script-facing dispatch and reflection. Physics, navigation, animation, UI, particles, rendering, shader, and glTF classes must not add a second script or scenario dispatch path.
- Existing Stage 1/2/3 projects, scenarios, trace schema, capture policies, goldens, package boundaries, and gates remain valid. New scenario actions and trace events are additive within schema `1`/`v:1`; existing field order and event ordering do not change.
- The supported-surface manifest and capability report remain authoritative for the exact implemented classes, members, resources, formats, flags, and diagnostics. Features outside the supported subset either fail with explicit unsupported diagnostics or are documented as out of scope; no subsystem silently degrades to an approximation.

### Determinism, fixed stepping, and math

- All Stage 4 simulation and rendering runs from the existing injected fixed-frame clock and seeded randomness. Physics ticks follow the project physics tick rate and the existing idle/physics phase ordering; no wall-clock timers, background threads, or host frame timing influence simulation, animation, particles, navigation, or capture output.
- Extend the pure value/math surface for 3D and gameplay types (including 3D vector/quaternion/basis/transform/projection/AABB/plane and curve/color/transform helpers needed by the supported surface) through generated metadata and Godot-compatible operators, conversions, and canonical trace encoding.
- Deterministic ordering rules cover body insertion, broadphase candidates, contact/narrowphase ordering, solver iterations, animation evaluation, particle updates, navigation path tie-breaking, UI layout traversal, draw ordering, and diagnostic emission. Ties resolve by stable object/order identifiers rather than map or pointer iteration order.
- Physics, particles, navigation, and rendering use reference implementations designed for repeatability. Floating-point behavior is documented and canonicalized for traces; rendered captures use exact or declared per-channel/sample tolerance policies where numerical differences are unavoidable.

### Physics 2D and 3D

- Implement a pure deterministic fixed-step physics world for 2D and 3D with supported static, rigid, character, and area bodies, collision shapes, layers/masks, gravity, damping, motion modes, monitoring, collision signals, and the public body/area APIs used by scripts and scenarios.
- Support shape overlap and ray/shape/point queries through the public direct-space/raycast APIs, including deterministic result ordering and stable filtering. Character movement supports `move_and_collide` and `move_and_slide` with declared floor/wall/ceiling/platform behavior.
- Support a bounded set of physics joints/constraints and collision response behavior where declared. Unsupported joints, soft bodies, cloth, advanced vehicle/physics-server internals, or solver modes fail explicitly rather than producing approximate results.
- Physics resources and bodies load transactionally with other resources; invalid shapes, layers, motion modes, or step settings produce stable diagnostics and no partial body registration. Physics limits bound body count, contact pairs, solver iterations, steps per frame, and query result counts.
- Physics state is synchronized with the scene tree and scripts at Godot-aligned phases so `_physics_process`, physics timers, animation callbacks, and collision signals observe a consistent world state. Existing `_process`/`_physics_process` and pause/process-mode behavior remains unchanged.

### Navigation 2D and 3D

- Implement navigation maps/regions/agents/obstacles and public navigation queries/path APIs for 2D and 3D. Navigation data supports the declared navmesh/grid subset, region links/layers, target/arrival behavior, and synchronous map updates so results are deterministic.
- Path queries use deterministic graph construction, tie-breaking, and funnel/path post-processing. Agent avoidance is bounded and deterministic; unsupported avoidance modes or complex dynamic navigation features fail explicitly.
- Navigation baking, where supported, is bounded, deterministic, and independent of editor-only state. Navigation resources load transactionally and report malformed or unsupported data with stable diagnostics.

### Animation

- Implement `Animation` resources, libraries, players, and a supported `AnimationTree` blend/state-machine subset with value, transform, property, method, and callback tracks, interpolation, loop/ping-pong, seeking, speed scaling, and deterministic fixed-frame sampling.
- Animation playback follows scene-tree processing order and respects pause/process modes and node validity. Method/callback tracks resolve through the shared binding and script dispatch path, including signals/await and freed-object safety.
- Animation limits bound track count, key count, blend/state nodes, and evaluation work. Unsupported track types, blend modes, or resource formats fail explicitly.

### Gameplay modules and TileMaps

- Implement `TileSet`/atlas resources and `TileMapLayer` layers/cells with supported tile data, transforms, visibility/modulation, physics layers, navigation layers, and rendering integration through the existing 2D presentation path.
- Implement supported gameplay helper nodes and resources such as curves/paths and followers, ray/shape casts, spring arms, remote transforms, 2D lights/occluders, and `CanvasModulate`. Their state and callbacks integrate with scene-tree lifecycle, physics queries, and the shared binding layer.
- New gameplay resources participate in existing UID, external resource, subresource, binary/text loading, transactional staging, retain/release, weak-reference, and free/tombstone behavior. Unsupported classes/members remain explicit failures.

### 3D scene, rendering, and presentation

- Implement the 3D scene model: `Node3D` hierarchy and transforms, 3D cameras, meshes and surfaces, materials, lights, environments, render targets, visibility/culling, and 3D node/resource reflection.
- Provide a deterministic reference 3D renderer for canonical RGBA8 captures covering declared camera projection/frustum, depth/culling, opaque and transparent ordering, texture sampling, supported lights/shadows, environment/background/fog/tone-mapping subset, and material properties. Windowed runs may present the same canonical output through the existing host presentation seam; live GPU presentation is not allowed to alter simulation or captured reference output.
- 3D rendering integrates with `Viewport`/`SubViewport` capture and existing camera/window/stretch behavior. Capture policies declare exact or tolerance comparisons with deterministic mismatch reporting; unsupported rendering features fail explicitly.
- Rendering limits bound meshes/surfaces/vertices, textures, lights, environment features, viewport sizes, and per-frame render work so malformed or extreme assets cannot hang or exhaust the runtime.

### Shaders and materials

- Implement a Godot Shading Language front end for the supported `canvas_item`, `spatial`, and `sky` shader subset: syntax, types, functions, control flow, uniforms, varyings, textures/samplers, supported built-ins, and stage-specific output semantics.
- Compile shaders into a deterministic intermediate representation evaluated by the reference renderer. `ShaderMaterial` and `set_shader_parameter`/parameter maps integrate with material and renderer state; shader errors report stable diagnostics with source locations.
- Shader limits bound source size, AST/instruction depth, loops, uniform/texture count, and evaluation steps. Unsupported shader types, includes, compute/particle shaders, advanced built-ins, and GPU-only features fail explicitly rather than compiling to a partial shader.

### UI, text, and fonts

- Implement `Control` layout with anchors, offsets, margins, minimum sizes, grow directions, container reflow, and viewport resize behavior in Godot traversal order. Provide the supported widget/container/theme/stylebox subset and GUI focus/hover/press/keyboard input propagation through the existing input queue and script input callbacks.
- Implement deterministic font resources and text layout for the declared font formats: glyph metrics, kerning, horizontal layout, fallback behavior where supported, text wrapping/alignment/clipping/overrun, and canonical glyph rasterization into registered atlases. Font and text limits bound glyph counts, atlas sizes, layout complexity, and fallback chains.
- Complex shaping, ligatures, bidirectional/complex-script layout, color emoji, and unsupported font formats fail with explicit diagnostics. UI/text behavior remains host-independent and captureable in headless/scenario runs.

### Particles

- Implement deterministic seeded particle simulation for supported `CPUParticles2D`/`CPUParticles3D` and `GPUParticles2D`/`GPUParticles3D` properties and process materials: emission shapes, amounts, lifetime, explosiveness, one-shot, preprocess, randomness, gravity, velocity, scale/color/curve parameters where declared.
- Particle simulation advances with the fixed frame clock and renders through the appropriate 2D/3D reference path. Particle limits bound active/total particle counts, emission shapes, curves, and per-frame simulation work. Unsupported particle shaders or processor features fail explicitly.

### glTF and asset import

- Extend the read-only asset import pipeline to parse glTF 2.0 JSON plus binary/embedded buffers and supported image textures, converting node hierarchy, transforms, meshes, materials, textures, cameras, lights, supported skins/skeletons, and animation clips into transactional engine resources stored in Bloodot's isolated cache.
- Honor supported `.import` sidecar options and reject output-affecting unsupported options. Import artifacts are deterministic, content-addressed, atomically written, corruption-recovered, and isolated across concurrent runs; the project and Godot editor caches are never modified or read as import artifacts.
- Unsupported glTF extensions, Draco/KTX2/BasisU/meshopt compression, sparse buffers, malformed accessors, unsupported primitive modes/material features, and missing external dependencies fail with stable diagnostics and leave no partial resource. Import limits bound node/mesh/animation/buffer sizes.

### Scripting, resources, and native surface

- Register all Stage 4 classes, properties, methods, signals, enums, constants, and resource types in the generated ClassDB/extension-API metadata and shared supported-surface manifest. Scripts and scenarios access them through the existing shared native binding layer, with Godot conversions, argument validation, reflection ordering, and stable unsupported diagnostics.
- Stage 4 resources load from text and binary scenes/resources through the existing transactional loader with UID, dependency, identity, retain/release, weak-reference, and free/tombstone semantics. Script attachment, autoloads, global class cache, signals, `await`, lifecycle callbacks, input, and runtime script error/backtrace behavior remain unified with Stage 3.
- Generated metadata and supported-surface evidence distinguish implemented, unsupported, and out-of-scope classes/members/formats. Every claimed surface entry links to scenario/golden/capture or baseline metadata evidence.

### Scenario, trace, capture, and conformance seam

- Keep the existing declarative scenario contract as the single primary seam and extend it additively within schema `1`: new actions cover physics state/queries, navigation paths, animation playback/sampling, tilemap inspection, UI layout/focus/input, text metrics/layout, particle seeding/sampling, 3D object/camera/light/material/shader setup, viewport render capture, and glTF/import loading.
- Extend trace schema `v:1` additively with normalized events for gameplay/3D state, collisions, navigation, animation, layout/input, particles, shaders, imports, and captures. Object references remain node paths or scenario-local labels; no host paths, addresses, or GPU/process details leak into traces.
- Extend capture actions and golden documents for 3D, UI/text, tilemaps, particles, and shaders using canonical PNG sidecars and declared exact-or-tolerance policies, reusing the existing image/audio capture and diff infrastructure. Structural oracle runs remain headless; capture oracle runs use the pinned render-capable oracle through public APIs and explicit capture profiles.
- Normal `blood test` and release verification remain offline and display-free, comparing checked-in traces, sidecars, and provenance. Explicit oracle regeneration/verification requires the pinned binary, reports unavailable-oracle/display diagnostics clearly, and validates fixture immutability and provenance. No private Godot C++ hooks or tests-enabled oracle build are required.

### Diagnostics, limits, CLI, and gates

- Preserve exit statuses: `0` success including nonfatal runtime script errors recorded as diagnostics/trace events; `1` project/asset/runtime/load failure; `2` CLI/scenario configuration failure; `3` unsupported feature request. New diagnostics have stable namespaces and codes for physics, navigation, animation, tilemap, UI/text/font, particles, 3D rendering, shader, glTF/import, and limits.
- Project settings affecting physics ticks, physics engine/backend selection, rendering, UI scaling, fonts, or import behavior are honored where declared or rejected explicitly as unsupported/output-affecting. Unknown non-output settings remain available through lookup.
- Existing CLI forms and capture flags remain valid. No unsupported fallback, silent approximation, or partial resource publication is introduced. Deterministic limits report stable limit diagnostics without trapping or hanging.
- Documentation, provenance, capability reports, and tier-one gates extend Stage 3 coverage to all Stage 4 surface. macOS arm64 and Linux x64 run check, lint, tests, release builds, and offline release conformance; the implementation records actual platform results and never claims an unexecuted platform gate.

## Testing Decisions

A good test observes externally visible behavior: public API values, scene-tree and physics/navigation state, animation samples, UI layout/focus, text metrics, particle samples, traces, diagnostics, exit statuses, rendered PNG/audio captures, project-tree digests, cache contents, and repeated-run determinism. Tests must not assert private structures, solver implementation details, shader IR layout, internal atlas layouts, or incidental host error wording. Stable diagnostic codes/paths, documented trace fields, declared capture policies, and public property/method results are contracts.

- **Primary seam: extended scenario conformance.** Real Godot fixture projects with text/binary scenes, resources, scripts, glTF/font assets, and Stage 4 nodes run through the same declarative scenario contract on Bloodot and the pinned oracle, producing normalized traces and capture sidecars. All gameplay/3D behavior that can be expressed through public APIs uses this seam; no parallel behavior harness is introduced.
- **Physics and navigation scenarios.** Fixed-step fixtures cover bodies/shapes/layers/masks, collision/area signals, character movement, ray/shape/point queries, joints where supported, navigation regions/agents/obstacles, path updates, and malformed/unsupported data. Scenarios verify phase ordering relative to `_physics_process`, timers, and scene-tree frames.
- **Animation and tilemap scenarios.** Fixtures cover library/player/tree playback, seeking/looping/ping-pong/blending, value/transform/method/callback tracks, signals, tile layers/tiles/transforms, tile physics/navigation data, and unsupported resource features. Direct pure tests cover interpolation/key sampling and malformed track/resource cases.
- **UI, text, and font scenarios.** Fixtures cover control anchors/offsets/containers, resize reflow, theme/stylebox inheritance, widget states, focus/keyboard/mouse GUI input, font metrics/kerning/fallback, wrapping/alignment/clipping, atlas rasterization, and malformed/unsupported font/text cases. Pure text/layout tests cover metric math and bounds where scenarios are too indirect.
- **Particle and 3D rendering scenarios.** Fixtures cover deterministic particle emission/process materials and captures, 3D transforms/cameras/meshes/materials/lights/environments/shadows, viewport composition, transparency/culling/depth ordering, and capture policies. Comparing rendered frames uses exact or declared tolerance policies with mismatch summaries; repeated runs require byte-identical outputs.
- **Shader scenarios and pure shader tests.** Fixtures cover supported `canvas_item`/`spatial`/`sky` shaders, uniforms/textures/built-ins, `ShaderMaterial` parameters, and compile/runtime diagnostics. Pure front-end tests cover tokenization, parsing, type checking, unsupported features, and bounded evaluation so malformed shaders fail without traps.
- **glTF/import and asset scenarios.** Standard glTF fixtures exercise hierarchy, meshes/materials/textures/cameras/lights/skins/animations, `.import` options, cache hit/rebuild/corruption/isolation, transactional failures, and project immutability. Pure codec tests cover malformed JSON/buffers/accessors/extensions and resource conversion.
- **Script and binding integration.** Scenarios exercise Stage 4 classes/members through GDScript, reflection, signals/await, lifecycle/free behavior, autoloads/global classes, and shared native dispatch, verifying that supported surface works and unsupported calls fail cleanly. They extend existing Stage 1/2/3 scripted fixtures rather than duplicating dispatch tests.
- **Determinism and isolation.** Every scenario runs in a temporary project copy with isolated cache/user/capture paths, fixed timestep, seeded randomness, canonical trace encoding, stable diagnostic order, and repeat-run byte-identical checks. Project fixture trees remain byte-for-byte unchanged; no test sleeps on wall-clock time or depends on GPU/display availability in offline runs.
- **Metadata, provenance, and capability contracts.** Generated metadata checks compare Stage 4 ClassDB/extension-API-derived surface, formats, flags, and diagnostics with pinned baselines and source hashes. Every claimed member/resource has linked scenario/golden/capture or metadata evidence; derived Godot tests/assets carry origin, commit/version, generator, license (MIT attribution), and digests. Checks reject stale digests and unlabeled runtime-only goldens.
- **Oracle regeneration and capture profiles.** Explicit oracle jobs regenerate structural traces and capture sidecars from the pinned oracle using public APIs and declared capture profiles; normal tests stay offline/display-free. Capture verification requires the render-capable oracle session when selected and reports unavailable-oracle/display failures clearly.
- **CLI, filesystem, and cache behavior.** Tests cover project settings, supported/unsupported options, exit statuses, read-only project behavior, atomic capture/cache/import writes, cache corruption/concurrency isolation, and repeated-run idempotence.
- **Tier-one gates and prior art.** macOS arm64 and Linux x64 run check, lint, tests, release builds, and offline release conformance; live display/GPU/audio smoke remains optional and un-gated. Tests extend the Stage 1/2/3 scenario/golden/provenance harness, Blood's sibling `*_tests.blood` pattern, and the existing pure renderer/codec test approach.

## Out of Scope

- Godot editor, project manager, debugger, profiler, asset library, script editor/LSP, editor-only import/bake tools, `@tool` execution, hot reload/file watchers, export system, export templates, GDExtension ABI, C#/.NET, and platforms beyond macOS arm64 and Linux x64.
- Networking/multiplayer/RPC transport, threads/workers, general OS/process/filesystem scripting APIs, web assembly/mobile/console targets, localization systems, and audio effects/spatial/3D audio or video codecs beyond Stage 2/3 coverage.
- Unsupported advanced rendering: ray tracing, global illumination/SDFGI/VoxelGI/lightmap baking, GPU compute, volumetric/advanced post-processing, full MSAA/supersampling parity, shader variants beyond the declared subset, GPU-driver-specific performance/visual guarantees, and live GPU presentation affecting canonical simulation or goldens.
- Unsupported gameplay/physics/animation breadth: soft bodies, cloth, fluid simulation, advanced vehicle physics, arbitrary physics-server extensions, full IK/constraint solvers, root-motion retargeting, animation compression formats, procedural navigation streaming/threads, and editor-only geometry/navigation baking variants.
- Unsupported text/font breadth: complex script shaping/ligatures/contextual substitutions, bidirectional/RTL layout, color emoji, dynamic fallback across arbitrary system fonts, and unsupported font formats.
- Unsupported glTF/asset breadth: Draco/KTX2/BasisU/meshopt compression, sparse buffers, unsupported extensions/primitives, FBX/OBJ/other 3D formats, animated image/video textures, and Godot editor `.godot/imported` artifact compatibility.
- Stage 3 upstream GDScript corpus follow-up divergences outside gameplay/3D integration (existing tracked parser/analyzer/warning/runtime/annotation/compiler buckets remain separately owned), and bug-for-bug compatibility with undocumented engine internals.
- Modifying upstream Godot or Blood repositories, linking upstream C++ code, or replacing Godot's third-party libraries.

## Further Notes

- **Stage context.** This is the fourth gated slice of the Stage 1 roadmap: gameplay and 3D (physics, navigation, animation, tilemaps, UI/themes, particles, 3D rendering, shaders, glTF/import, text/fonts, and gameplay modules). Stage 5 authoring and delivery remains a separate spec.
- **Seam review.** The primary seam remains the declarative scenario/trace/golden contract, extended additively within schema `1`/`v:1` with new actions, normalized events, and PNG/audio capture policies. Pure subsystem tests are reserved for malformed-input/codec/math cases the scenario seam cannot isolate; no subsystem gets a separate oracle profile or private Godot hook.
- **Delivery order.** Land the shared 3D math/value extensions and deterministic physics/navigation substrate first; then 3D scene/rendering and shader reference evaluation; then animation, tilemaps/gameplay nodes, particles, UI/text/fonts, and glTF/import; keep every slice evidence-backed in the supported-surface manifest and preserve earlier goldens at each step.
- **Risks and mitigations.** Highest-divergence areas are solver/contact ordering, floating-point 3D rendering, shadow/transparency/lighting parity, shader language breadth, font shaping/rasterization, UI layout/focus ordering, particle determinism, and glTF conversion edge cases. Mitigate with deterministic reference implementations, fixed-step seeded simulation, explicit capture tolerance policies, pure codec/parser tests, generated metadata, bounded limits, and oracle scenarios.
- **Strictness boundary.** Malformed or unsupported gameplay/3D assets fail transactionally with stable diagnostics; unsupported classes/members/features fail with unsupported-feature diagnostics and exit class 3; nonfatal runtime script errors retain Stage 3 abort/return semantics and trace diagnostics. No silent approximations or partial successful loads.
- **Rollback and licensing.** Fixtures remain standard Godot projects and assets; Bloodot never rewrites project files or Godot editor caches. Derived Godot tests, glTF/font/text fixtures, and generated metadata carry origin, upstream commit/version, generator, license (MIT attribution where applicable), and digests. The same project remains runnable unchanged in pinned upstream Godot.
- **Supported surface is live.** Generated capability reports, metadata descriptors, and supported-surface evidence remain the source of truth for exact classes/members/formats/flags; prose documentation summarizes workflow, guarantees, known divergences, and out-of-scope areas without freezing exhaustive API lists.
- **Platform honesty.** Tier-one gates require executed results on both macOS arm64 and Linux x64; if a host cannot run one platform, the spec's implementation records that gate as unverified rather than claiming parity. Optional real-display/GPU smoke behavior remains documented but un-gated.
