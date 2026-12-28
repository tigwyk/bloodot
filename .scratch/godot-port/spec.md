# Bloodot Stage 1: Godot 4.9 Headless Core in Blood

Status: ready-for-agent

## Problem Statement

The Godot engine is implemented in C++ (the local checkout is roughly 1.7 million lines across core, scene, servers, drivers, platform, modules, editor, and main, with 833 documented classes). Blood is a self-hosted language with ownership checking, declared effects, capability-gated packages, a standard library, and reusable first-party packages. The goal is to port Godot's engine behavior to Blood so the runtime can be maintained in Blood and built on Blood's stdlib and packages.

Starting with an empty Blood workspace and translating all of Godot in one pass is unverifiable. There is no way to tell whether the port matches Godot until large subsystems exist, and a large port would silently diverge from Godot semantics, break existing Godot projects, and be impossible to roll back. The project needs a first executable slice that loads real Godot projects through Blood, exposes the same observable engine semantics, and proves parity against a pinned upstream Godot binary before later subsystems are added.

## Solution

Build Bloodot, a Blood workspace containing a Godot-compatible runtime, delivered in gated stages. This spec covers Stage 1: a headless engine core written in Blood that loads an existing Godot 4.9 project's settings and text resources, instantiates and runs a Godot scene tree without scripts, and emits a deterministic machine-readable trace of lifecycle, processing, signals, deferred calls, timers, properties, and diagnostics.

Stage 1 gives a game developer or engine contributor a working headless runtime for scriptless text scenes and a conformance harness that compares every supported behavior with the pinned upstream Godot oracle. The runtime never modifies the project directory, reports unsupported surface explicitly, and can be rolled back by running upstream Godot on the same project. Later stages add rendering, audio, GDScript, physics, 3D, the editor, export, and extra platforms on top of the same package boundaries and conformance seam.

## User Stories

1. As a game developer, I want to load an existing Godot project with `bloodot run --headless` so that I can exercise it without building the C++ engine.
2. As a game developer, I want the project's main scene selected from its project settings, or overridden by the command line, so that runs match how Godot starts my project.
3. As a game developer, I want `res://` and `user://` paths resolved with Godot's rules so that resources and user data are found in the expected locations.
4. As a game developer, I want text scenes and text resources to load unchanged so that I can reuse existing `.tscn` and `.tres` content.
5. As a game developer, I want subresources, external text resources, instanced scenes, and property overrides instantiated with Godot's semantics so that composed scenes look like they do in Godot.
6. As a game developer, I want node paths, node owners, scene-unique names, and groups resolved consistently so that scene structure and lookups behave the same.
7. As a game developer, I want resource UIDs and path fallbacks resolved consistently so that resources referenced by UID or path load correctly.
8. As a game developer, I want node enter, ready, exit, and free lifecycle ordering to match Godot so that I can reason about initialization and teardown.
9. As a game developer, I want process modes, pause state, process priorities, and tree processing order to match Godot so that frame execution order is predictable.
10. As a game developer, I want deferred calls flushed at the same points as Godot so that mutations during iteration have identical effects.
11. As a game developer, I want timers to advance and emit timeout at the same frames as Godot so that timing-sensitive scenes behave the same.
12. As a game developer, I want signal connections, argument binding, connection flags, and emission order to match Godot so that event-driven scenes behave the same.
13. As a game developer, I want signals to disconnect from freed receivers and weak references to report validity correctly so that dangling receivers are handled safely.
14. As a game developer, I want properties to use class defaults, type checks, conversions, and setter/getter behavior consistent with Godot so that scene data validates and round-trips through reflection.
15. As a game developer, I want methods invoked by name through `Variant` and `Callable` to apply Godot's argument conversion and error semantics so that dynamic calls behave the same.
16. As a game developer, I want `GodotString`, `StringName`, `NodePath`, containers, and `Variant` values to follow Godot's observable semantics so that text, lookup keys, and values compare and convert correctly.
17. As a game developer, I want `Node2D` and `CanvasItem` transform, visibility, and ordering properties available even without drawing so that 2D scenes load and expose the right state.
18. As a game developer, I want fixed frame timing and a seeded random source so that repeated headless runs produce identical results.
19. As a game developer, I want Godot-compatible diagnostics, exit codes, and command-line behavior for supported options so that CI scripts can rely on them.
20. As a game developer, I want unsupported classes, methods, properties, formats, and flags to fail explicitly so that I never receive silently wrong behavior.
21. As a game developer, I want the project directory left byte-for-byte unchanged so that I can switch back to upstream Godot at any time.
22. As a game developer, I want `user://` mapped to Godot's per-project user directory settings so that existing user data remains usable.
23. As a game developer, I want a separate cache directory keyed by content and runtime version so that Godot's editor cache is not corrupted.
24. As a game developer, I want interrupted cache writes to leave no partial cache and rebuild safely on the next run so that failures are recoverable.
25. As a QA engineer, I want one scenario runner that drives real Godot projects through both Bloodot and the upstream oracle so that parity is tested at the highest possible seam.
26. As a QA engineer, I want traces normalized into stable JSON Lines with object references expressed as paths or scenario-local labels so that trace diffs are meaningful and deterministic.
27. As a QA engineer, I want goldens generated from and pinned to the upstream Godot commit so that behavioral changes are explicit, reviewed, and reproducible.
28. As a QA engineer, I want class metadata checked against the upstream API dump so that dispatch names, signatures, inheritance, properties, signals, and enums cannot drift silently.
29. As a QA engineer, I want unsupported-feature scenarios to assert explicit failure so that partial implementations do not masquerade as compatibility.
30. As a QA engineer, I want text config, scene, and resource parser tests over malformed and adversarial inputs so that bad projects produce diagnostics instead of crashes or traps.
31. As a QA engineer, I want every scenario to run against a temporary project copy with isolated cache and user directories so that tests do not leak state or mutate fixtures.
32. As a QA engineer, I want repeated runs to produce identical traces and project digests so that nondeterminism is caught automatically.
33. As an engine contributor, I want core packages to have no FFI and no host capabilities so that platform access is confined to one adapter boundary.
34. As an engine contributor, I want Godot-facing values modeled separately from Blood's native strings and containers so that ownership rules stay enforceable and Godot semantics stay exact.
35. As an engine contributor, I want object identity represented by stable handles with tombstones so that freed objects are observable and cannot be accessed through dangling references.
36. As an engine contributor, I want time and randomness injected through services so that stage-one runs are single-threaded and deterministic.
37. As an engine contributor, I want class descriptors generated deterministically from the pinned upstream API and checked in with provenance so that generated metadata is reviewable.
38. As an engine contributor, I want a supported-surface manifest that records implemented classes, members, formats, and flags so that coverage is explicit and testable.
39. As an engine contributor, I want new formats, classes, and backend adapters to be added behind existing package boundaries so that later stages do not reshape Stage 1.
40. As an engine contributor, I want engine packages usable as workspace dependencies with injected services so that later game-facing and editor front ends can compose them.
41. As a CI maintainer, I want checks, tests, and builds to run on macOS arm64 and Linux x64 using the pinned Blood toolchain so that parity work is enforced on both tier-one targets.
42. As a CI maintainer, I want golden regeneration to be a separate, explicit job that requires the pinned oracle binary so that normal tests stay fast and offline.
43. As a tooling developer, I want the trace schema versioned and documented so that external tools and agents can consume traces safely.
44. As a tooling developer, I want a machine-readable capability report listing supported and unsupported surface so that editors and agents can discover what Bloodot implements.
45. As a maintainer, I want upstream Godot source kept out of the build and used only as reference and oracle so that the port remains a Blood implementation, not a C++ wrapper.
46. As a maintainer, I want MIT attribution and provenance recorded for copied fixtures and derived behavioral references so that redistribution remains compliant.
47. As a maintainer, I want every stage gated by conformance evidence before it is marked supported so that compatibility claims stay honest.
48. As a maintainer, I want a documented path to the remaining stages so that Stage 1 decisions do not block the full Godot port.
49. As a game developer, I want arrays, dictionaries, and packed arrays to share storage after assignment while packed built-in properties return copies, so that mutation and copying behave exactly as in Godot.

## Implementation Decisions

**Baseline and oracle**

- The local Godot checkout at commit `b729a56c89` (Godot 4.9 development) is the behavioral oracle. The Blood checkout at commit `015cec89e` is the toolchain and package baseline. Both revisions are pinned and recorded with generated artifacts and trace metadata.
- Godot's C++ source is reference material and test oracle only. Nothing from the Godot C++ build is linked into the Bloodot runtime.
- Upgrading either pin is a separate reviewed change that regenerates the API manifest and goldens and shows every behavioral diff.

**Package boundaries**

- `bloodot.core` is pure Blood with no host capabilities and no FFI. It owns Godot values (`GodotString`, `StringName`, `NodePath`, `Variant`, math value types, arrays, dictionaries, packed arrays), object identity and lifetime, `ClassDB` dispatch metadata, signals and callables, deferred calls, resource identity, and deterministic random helpers.
- `bloodot.formats` is pure Blood and owns Godot text format parsing: project settings/ConfigFile, text scene and resource documents, text `Variant` values, resource references, and UIDs. Stage 1 is read-only.
- `bloodot.scene` is pure Blood and owns `MainLoop`, `SceneTree`, `Node`, `Node2D` and `CanvasItem` state, `Timer`, `PackedScene` instantiation, ownership, groups, unique names, process modes, and lifecycle ordering.
- `bloodot.runtime` composes the engine and owns the `bloodot` command-line entry point, the filesystem mapping adapter, clock and random service adapters, diagnostics output, and cache management. Host capabilities and any unavoidable FFI are confined to this package. Stage 1 requires filesystem, clock, and random access; no FFI is expected.
- `bloodot.conformance` is a test-only package. It owns the scenario runner, oracle invocation, trace normalization, golden comparison, fixture projects, and reference probes. It may require the process capability to launch the oracle.
- Only contracts actually used in Stage 1 are created. Render, display, audio, physics, script, and editor services are added in later stages when they have real implementations, not as empty Stage 1 abstractions.
- Blood's existing stdlib and first-party packages are consumed at the pinned Blood revision rather than forked, vendored unchanged only where Blood's workspace rules require it. Later stages reuse `pkg/ui`, `pkg/gpu`, `pkg/audio`, `pkg/image`, and `pkg/shader` behind their own package boundaries.

**Object and class semantics**

- Godot object identity uses stable handles with generational slots and tombstones. The scene tree owns nodes; resources use explicit retain/release counts in an engine-owned resource store, matching Godot's `RefCounted`/`Resource` semantics without hidden Blood refcounts or shared mutable references. Weak references and validity checks observe tombstones. Any future cross-task sharing uses Blood's linear `Shared<T>` behind message boundaries. No raw pointers cross the engine API.
- Signals hold receiver object handles plus callables. Freeing a receiver disconnects its connections; emitting to a freed receiver cannot call stale memory or stale state.
- `ClassDB` descriptors and dispatch metadata are generated in Blood from the pinned upstream extension API dump. Descriptors cover class names, inheritance, methods, properties, signals, enums, constants, and argument/return types. The generated result is checked in with a source hash and is deterministic.
- Every descriptor member has an implementation binding or is marked unsupported. The supported-surface manifest is the source of truth for what Bloodot claims. Calling an unsupported member returns a Godot-style failure and emits a stable diagnostic code. Loading a project that requires unsupported surface fails with a diagnostic rather than silently substituting behavior.
- Native class behavior behind a descriptor is implemented in Blood. Stage 1's acceptance fixture and manifest cover at minimum `Object`, `RefCounted`, `Resource`, `PackedScene`, `Callable`, `WeakRef`, `Node`, `CanvasItem`, `Node2D`, `Timer`, `MainLoop`, `SceneTree`, `ConfigFile`, and `Gradient`, plus the basic built-in resource value types needed by the fixture format. The manifest, not prose, is authoritative for the exact supported set.
- `GodotString` uses Godot's UTF-32 code-unit semantics for length, indexing, comparison, and encoding behavior. `StringName` uses an intern table with stable equality within a run. `NodePath` preserves Godot path segment semantics.
- `Variant` is a closed Blood sum type preserving Godot's null, bool, 64-bit integer, 64-bit float, string, math value types, containers, packed arrays, and object handles. Typed arrays and typed dictionaries enforce Godot's type constraints. Array, Dictionary, and Packed*Array values use shared, handle-backed storage in the engine-owned value store: assignment aliases the same storage, so mutation through one name is observed through the other. `duplicate()` creates independent storage. Built-in class property getters and method returns copy packed arrays at the boundary, so mutating a returned packed array does not change the owner until the modified value is assigned back. Blood has no hidden reference counting or copy-on-write, so this shared storage is explicit engine state; cases are matched against the oracle rather than assumed.
- Blood's native strings, vectors, and maps are not used as Godot-visible values. Conversion happens only at scripting, platform, and FFI boundaries.
- Property access applies class defaults, type checking, conversion rules, and getter/setter behavior matching Godot. Method calls through `Variant` and `Callable` use the same conversions and report Godot-style failure results.

**Project, resources, and scenes**

- Project settings load from `project.godot` using Godot's ConfigFile syntax and setting-name semantics. The main scene and user-data directory settings are honored.
- The virtual filesystem maps `res://` to the project root and `user://` to the Godot-compatible per-project user directory derived from project settings. Normal runs treat `res://` as read-only.
- Bloodot uses its own cache directory, defaulting to the OS cache location and overridable by flag. It never writes into Godot's editor cache directory. Cache entries are keyed by source content hash and Bloodot version, written atomically through temporary files and rename, and safe to delete or rebuild. A corrupt or incomplete cache entry is discarded and rebuilt.
- Resource UIDs resolve from resource headers, sidecar UID files, and path fallback. A UID cache may be built in Bloodot's cache directory; the project directory is never modified.
- Stage 1 reads text `.tscn`, text `.tres`, and ConfigFile data. Binary `.res`/`.scn`, imported assets, and binary variant payloads are rejected with explicit unsupported diagnostics. Unsupported feature tags or newer config versions fail before partial scene loading.
- `PackedScene` supports subresources, external text resources, scene instancing, property overrides, node ownership, groups, unique names, and stored connections for the supported class set. Unknown or unsupported resource types produce diagnostics at the referencing node.
- Lifecycle order, process modes, pause behavior, process priorities, deferred-call flush points, timer ticks, signal ordering, and free/queue-free timing follow the oracle. Where Godot has subtle ordering behavior, the ordering is captured as an executable conformance scenario instead of duplicated prose assumptions.
- Stage 1 is single-threaded. All time and randomness come from injected services. Fixed timestep and seeded randomness drive deterministic scenarios.

**CLI, trace, and diagnostics**

- The runtime exposes a `bloodot run` command accepting project path, headless mode, explicit scene override, fixed frames-per-second, a frame or time quit limit, random seed, cache directory, and trace output path. Unsupported Godot command-line options fail explicitly with usage diagnostics.
- Stage 1 supports headless execution only. Windowed/display options report that display support is not yet implemented rather than silently running without a window.
- Diagnostics are machine-readable events with stable codes and severity, plus human-readable text. Invalid project data produces diagnostics and a failing exit status; internal invariant violations may trap.
- Exit status distinguishes success, project/runtime failure, command-line/configuration failure, and unsupported feature requests. The conformance suite locks these for supported paths.
- Traces are newline-delimited JSON with an explicit schema version. Events cover run start/finish, project load, node add/remove, lifecycle, frame start/finish, signal emission, deferred flush, timer timeout, diagnostics, and requested snapshots.
- Trace object references are normalized to node paths or scenario-local labels; raw pointer values, allocation addresses, absolute host paths, and generation counters never appear. Floats use a canonical representation. The trace contract is Bloodot's own stable tooling interface, not a copy of Godot's internal logging.

**Conformance seam and migration mechanics**

- The single primary test seam is the scenario contract: a real Godot fixture project plus a declarative step list and snapshot requests, producing a normalized trace. Both upstream Godot (through a GDScript oracle driver using only public Godot APIs) and Bloodot (through its built-in runner) produce the same trace schema and event vocabulary.
- Scenarios can load a scene, advance fixed frames, call supported methods on publicly reachable objects/resources or by node path, read and write properties, hold returned values in scenario-local variables (including alias assignments), invoke supported built-in container methods, wait for signals/timers, request snapshots, and expect diagnostics. The scenario actions are restricted to public engine behavior.
- A checked-in golden is the normalized oracle trace for a pinned upstream revision. Normal tests compare Bloodot against checked-in goldens and do not require the oracle binary or network. Golden regeneration requires the pinned oracle binary and produces a reviewable diff.
- The port proceeds as expand, migrate, verify, contract: add Bloodot packages alongside the untouched upstream checkout; migrate one supported slice/class/format at a time; verify against oracle scenarios and metadata diffs; only remove an oracle dependency after the supported manifest and conformance gate cover it.
- Mixed-version safety is preserved by never rewriting project files. Stage 1 reads only. Any future writer must produce files that upstream Godot can open and must be gated by round-trip tests in both engines before being enabled.
- Unsupported features and partial failures are observable in traces and exit status. Cache rebuilds and scenario runs are idempotent; concurrent runs use separate cache and temporary directories.

**Licensing and provenance**

- Godot is MIT licensed. Copied fixtures, upstream documentation extracts, and any derived test data retain the upstream copyright and MIT notice. A provenance manifest records the upstream commit, origin, and content digest for checked-in reference data.
- The Bloodot implementation is original Blood code written against observed behavior, the public class surface, and upstream documentation unless a file explicitly carries an upstream notice.

## Testing Decisions

A good test observes externally visible engine behavior, is deterministic, runs in isolation, and fails only when behavior changes. Traces, exit statuses, diagnostics, snapshots, and on-disk side effects are the assertions. Tests must not assert internal slot layout, parser node shapes, private helper names, or incidental log wording; stable diagnostic codes and documented trace fields are acceptable contracts.

- **Primary seam: scenario conformance.** Test projects with `.tscn`, `.tres`, and `project.godot` fixtures run through the same scenario contract on Bloodot and the pinned oracle. The fixture corpus covers project settings, VFS mapping, resource loading, instancing, overrides, ownership, groups, unique names, lifecycle, process modes, pause, priorities, deferred calls, timers, signals, connection flags, freeing, weak references, properties, reflection calls, container aliasing and packed-property copy-on-get, `Node2D` state, determinism, and unsupported-surface failures.
- **Container aliasing scenario.** One conformance scenario exercises both container rules through public APIs. It obtains `Array`, `Dictionary`, and `PackedByteArray` values from a `ConfigFile` fixture, assigns each to a second scenario variable, mutates through one name, and snapshots both names to prove they share storage. It then loads a `Gradient` resource, reads its packed `colors` property into a variable, mutates the returned value without reassigning, snapshots the resource to prove the owner is unchanged, assigns the modified value back, and snapshots the resource to prove the property changed. The oracle driver and Bloodot runner execute the same steps via public API and must produce identical traces.
- **Oracle goldens and versioning.** Goldens are generated from the pinned Godot commit and checked in. Tests compare normalized traces and snapshots. Regeneration is explicit and requires the oracle binary; normal test runs are offline. Upstream pin upgrades must show golden diffs in review.
- **Class surface contract.** A generated metadata check compares Bloodot's `ClassDB` descriptors and supported manifest with the pinned upstream API dump: class names, inheritance, methods, property names/types, signals, enums, constants, and argument/return types. Differences are failures unless the manifest explicitly records an unsupported item.
- **Pure codec and value tests.** Text ConfigFile/scene/resource parsing, `Variant` text encoding/decoding, numeric conversions, Godot string/path/name semantics, and malformed inputs get direct Blood tests because the scenario seam cannot isolate every failure mode. Tests cover truncation, wrong types, duplicate subresource IDs, bad references, extreme numbers, and round-trip-safe tokenization. Parser fuzzing uses deterministic seeds and minimal repro fixtures; crashes or traps from untrusted project data are failures.
- **CLI and filesystem behavior.** Tests assert headless invocation, exit status mapping, unsupported flag handling, read-only project behavior, isolated `user://` and cache paths, atomic cache writes, corrupt cache recovery, and repeated-run idempotence. The project tree digest is captured before and after runs and must be unchanged.
- **Determinism and isolation.** Every scenario runs in a temporary copy with isolated user and cache directories, fixed timestep, seeded randomness, canonical trace encoding, and locale-independent formatting. Running a scenario twice must produce identical traces. Object references use paths or scenario-local labels so allocation order cannot leak into outputs. Tests never sleep on wall-clock time.
- **Prior art.** Godot's existing core, scene, and server unit tests provide behavioral cases to convert into public scenarios; Godot's GDScript test corpus is the future model for scripting-stage conformance but is out of scope here. Blood's sibling `*_tests.blood` pattern, its deterministic GPU simulation service, its CPU reference shader tests, and its offline audio verification provide the patterns for deterministic doubles and golden artifacts.
- **Tier-one targets and gates.** `blood check`, `blood lint`, `blood test`, and a release-mode build run on macOS arm64 and Linux x64 against the pinned Blood toolchain. Conformance fails if a manifest item has no evidence or if a golden has no recorded oracle provenance.

## Out of Scope

- Display server windows, input events, rendering, GPU pipelines, shaders, textures, imported assets, frame capture, audio, and movie writing.
- GDScript parsing, analysis, compilation, bytecode/VM execution, autoload scripts, script hot reload, and the editor's script language server.
- Physics 2D/3D, navigation, animation players/trees, tilemaps, particles, UI controls/themes, 3D nodes, cameras, lighting, XR, multiplayer/networking, and localization.
- Binary `.res`/`.scn` resources, text writers, scene/resource/project writers, resource import pipelines, Godot's editor cache format, and any in-place project updates.
- The Godot editor, project manager, debugger, profiler, asset library, export system, export templates, GDExtension ABI, the C#/.NET module, and platform export/OS integration beyond headless macOS arm64 and Linux x64.
- Modifying the upstream Godot or Blood repositories, linking upstream C++ code into Bloodot, or replacing Godot's third-party libraries.
- Guaranteeing bug-for-bug compatibility with unsupported features or matching Godot's undocumented internal implementation details.
- Scripting-stage or later-stage user stories (rendering, GDScript, physics, 3D, editor, export, additional platforms) are not part of this Stage 1 implementation.

## Further Notes

- **Stage 2 — Presentation:** display, windowing, input, 2D rendering, viewport capture, and audio using Blood's desktop/GPU/audio packages; binary resource formats and asset import into Bloodot's cache; oracle scenarios extended with frame and audio-capture comparisons.
- **Stage 3 — Scripting:** GDScript front end, analyzer, compiler/VM, built-in classes, and oracle-driven conformance against upstream GDScript tests; only then can typical scripted projects run.
- **Stage 4 — Gameplay and 3D:** physics 2D/3D, navigation, animation, tilemaps, UI controls/themes, particles, 3D rendering, Godot shader language, glTF/import, text/fonts, and gameplay modules.
- **Stage 5 — Authoring and delivery:** editor, project manager, import/export pipeline, export templates, GDExtension, additional platforms, and networking/multiplayer. C#/.NET support is a separate decision because it embeds another runtime.
- **Seam review:** the intended primary seam is the scenario conformance contract described above. Pure codecs and metadata checks are the only lower-level seams. If stakeholders expect a different seam, resolve that before implementation because every stage depends on it.
- **Live inventories:** supported class and method lists stay in the generated manifest and capability report, not in this spec or prose docs, because Godot's API surface changes with the pinned revision.
- **Risks:** exact `Variant`/container semantics, subtle lifecycle and deferred ordering, UTF-32 string behavior, and later GDScript/threading semantics are the highest-divergence areas. Stage 1 addresses the first three with oracle scenarios and keeps the package boundaries ready for the fourth.
- **Third-party libraries:** later stages prefer Blood stdlib or first-party packages. Where a third-party C library must remain, it is isolated behind a platform or codec boundary with explicit capability/FFI grants and preserved license notices.
