# 11: Script node lifecycle, processing, and `@onready`/`%UniqueName`

**What to build:** Scripted nodes observe Godot lifecycle and frame callbacks in the right order: `_enter_tree`, `_ready`, `_exit_tree`, `_notification`, `_process`, and `_physics_process` with delta, process mode, pause state, priority, and automatic processing enablement; deferred-call ordering and scripted frame advancement match the engine clock. `@onready` initializers run after tree entry and before ready, using `$Child` and `%UniqueName` node lookup through the established script-to-native path. Scripted scenes produce normalized lifecycle traces and oracle-matched captures.

**Blocked by:** 10 (Script attachment, scene property overrides, and stored connections)

**Status:** resolved

- [x] Script lifecycle callbacks `_enter_tree`, `_ready`, `_exit_tree`, and `_notification` execute in Godot tree order, including parent/child ordering, script replacement/clear, and free/exit behavior, with normalized lifecycle trace events.
- [x] `_process`, `_physics_process`, deferred calls, and process-mode/pause/priority/auto-enable rules follow the deterministic frame clock and match oracle ordering relative to other node callbacks and pending frees.
- [x] `@onready` initializers execute after tree entry and before `_ready`, with `$Child` and owner-scoped `%UniqueName` resolution via the baseline shared binding path; missing/invalid node lookups and initializers produce stable diagnostics.
- [x] Scripted frame advancement and presentation/audio changes produce oracle-matched captures and traces in headless and windowed runs for the same fixed frame count; free/replace during lifecycle cancels callbacks safely. **Note:** presentation capture verifies script-driven sprite/audio property changes; audio stop-tail behavior remains an explicit oracle difference note.
- [x] Scenario fixtures and oracle-derived goldens cover lifecycle ordering, process modes/pause/priority, deferred calls, `@onready`/`%`/`$`, free/replace, and captures; text/binary parity holds, repeated runs are byte-identical, and earlier goldens remain valid. **Partial:** `script-lifecycle-diagnostics` is a labeled Bloodot runtime golden; lifecycle/process/await/replacement/presentation cases are oracle-derived.

## Comments

- Resolved on `integration/godot-stage-3`: implemented single hook-driven binding lifecycle traversal (runtime duplicate walker removed), `_enter_tree`/`_ready`/`_exit_tree`/`_notification`/`_process`/`_physics_process`, process mode/pause/priority/auto-enable, deferred ordering, `@onready`/`$`/`%UniqueName`, cancellation on free/replace, and lifecycle signal await bridge. Added `script-lifecycle-*` fixtures/goldens and focused tests; 309 tests and 123 oracle/release cases pass. Follow-ups: audio stop-tail capture parity and inherited lint advisory cleanup for final gate.
