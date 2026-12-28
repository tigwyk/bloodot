# 09: SceneTree lifecycle and processing

**What to build:** SceneTree lifecycle and frame processing order matching Godot. Nodes receive enter, ready, exit, and free notifications and signals in the same order as Godot, including nested trees, reparenting, removal, and deferred freeing. Process modes (`inherit`, `pausable`, `when_paused`, `always`, `disabled`), SceneTree pause state, process priorities, processing order, and physics/process frame phases match the oracle. Deferred flush points and `queue_free` timing line up with frame phases, and `MainLoop`/`SceneTree` signals such as frame-start signals emit in oracle order. Invalid tree operations report Godot-style errors instead of corrupting tree state.

**Blocked by:** 08 (Object lifetime, signals, and deferred calls)

**Status:** resolved

- [x] A conformance scenario traces enter, ready, exit, and free ordering for nested nodes, reparenting, removal, and queue-freeing; the normalized trace matches the oracle.
- [x] Process mode inheritance, pause, priorities, and processing order match oracle traces for the fixture.
- [x] Deferred flush points and node deletion timing match the oracle during frame phases.
- [x] Supported `MainLoop`/`SceneTree` frame signals emit in oracle order, and invalid tree operations produce diagnostics without corrupting the tree.
- [x] Repeated deterministic runs of the lifecycle and processing scenarios produce identical traces.

## Comments

- Resolved on `integration/godot-stage-1`: `scene/tree.blood` and `runtime/lifecycle.blood` implement enter/ready/exit/free ordering, reparenting, removal, queue-free timing, process modes/inheritance/pause/priorities, and `SceneTree` frame signals (with `MainLoop` in the supported manifest). `scene-tree-lifecycle`, `scene-tree-probes`, `scene-tree-processing`, `scene-tree-frames`, and `scene-tree-errors` match the oracle and repeat deterministically.
