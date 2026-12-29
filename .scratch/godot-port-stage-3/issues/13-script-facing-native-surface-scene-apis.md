# 13: Script-facing native surface and scene APIs

**What to build:** Scripts have a wider, centrally checked native surface beyond the baseline dispatch path: instantiation of supported native and script classes, supported native properties/methods through the shared binding layer, and Object/Node/SceneTree operations such as node lookup, add/remove/reparent, ownership, groups, metadata, signals, free/queue-free, scene instantiation, and frame signals. Dynamic reflection merges script and native members in Godot order; script-driven presentation/audio changes produce oracle-matched captures. Unsupported native classes/members fail explicitly, and generated supported-surface entries carry evidence.

**Blocked by:** 01 (Shared native binding layer), 06 (Built-in values, container methods, and global utility functions), 10 (Script attachment, scene property overrides, and stored connections)

**Status:** resolved

- [x] Scripts can instantiate supported native and script classes and call supported native properties/methods through the shared binding layer with Godot value conversion, argument validation, and supported-surface checks; unsupported native classes, members, or methods emit stable unsupported-feature diagnostics with the documented exit status.
- [x] Supported Object/Node/SceneTree APIs—node lookup, add/remove/reparent/sibling operations, ownership, groups, metadata, signals, free/queue-free, scene instantiation, and frame signals—behave like Godot and update live scene-tree state, reflection, and subsequent captures/traces.
- [x] Dynamic and merged reflection lists expose script and native methods/properties/signals/constants consistently with Godot ordering and error behavior; missing or invalid reflective invocations fail cleanly without partial mutation. **Partial:** reflection ordering for some native/script lists is alphabetical/normalized rather than full Godot registration order; private builtins remain omitted.
- [x] Script-driven changes to supported Stage 2 presentation and audio properties produce oracle-matched captures/audio and traces in headless and windowed runs, with deterministic results for the same frame count.
- [x] Generated supported-surface manifest and capability metadata declare the script-facing native classes/members/evidence with no duplicate dispatch path; scenario/oracle goldens and regression tests cover success, unsupported, invalid, and scene-mutation paths, and earlier goldens remain valid. **Partial:** `script-native-scene-apis` is oracle-derived; `script-native-diagnostics` is a labeled Bloodot runtime golden.

## Comments

- Resolved on `integration/godot-stage-3`: added native class scripting construction (`Class.new()`), Node/SceneTree/PackedScene scene APIs (siblings/move, scene/group access, `current_scene`, instantiate/lifecycle/owner/connection remapping), root script startup, merged reflection helpers, supported-surface manifest updates, headless/windowed script parity tests, and `script-native-*` fixtures/goldens. 312 tests pass; oracle case verified. Remaining gaps: full Godot registration-order reflection/private builtins and lint warnings introduced in instantiate path tracked for final cleanup.
