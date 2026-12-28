# 10: Timers, Node2D state, and deterministic runs

**What to build:** `Timer` behavior and basic 2D node state, plus the deterministic runtime and command-line contract. Timers support autostart, one-shot, wait time, process mode, and timeout signaling with the same frame behavior as Godot. `Node2D` and `CanvasItem` expose transform, visibility, and ordering properties through reflection and snapshots without drawing. Time and randomness come from injected services, so `--fixed-fps`, `--quit-after`, `--seed`, and `--trace` produce repeatable traces with no wall-clock or thread-scheduling dependence. Headless-only execution is explicit: windowed/display options report unsupported behavior. Unsupported command-line options and runtime failures use the documented exit-status mapping and diagnostics.

**Blocked by:** 09 (SceneTree lifecycle and processing)

**Status:** resolved

- [x] Timer conformance scenarios match oracle timeout frame order, pause/process-mode behavior, autostart, one-shot mode, and signal timing.
- [x] `Node2D` and `CanvasItem` transform, visibility, and ordering properties round-trip through reflection and snapshots matching the oracle; tree ordering is correct.
- [x] `--fixed-fps`, `--quit-after`, `--seed`, and `--trace` runs produce identical traces across repeated runs, with injected clock and randomness only.
- [x] Documented exit statuses and diagnostics cover success, project/runtime failure, CLI/config failure, and unsupported-feature requests; windowed mode fails explicitly without starting a partial run.
- [x] Trace output contains the required normalized events and snapshots for the full Stage 1 scenario set, without host paths or pointer values.

## Comments

- Resolved on `integration/godot-stage-1`: `scene/node.blood`/`scene/node2d.blood` implement Timer autostart/one-shot/wait/pause/process modes and Node2D/CanvasItem state, including raw-transform retention across reparent with `keep_global_transform`. `timer-behavior`, `timer-modes`, and `node2d-state` match the oracle (including direct member calls for every claimed surface method); injected `RuntimeServices` drive fixed fps/seed; `README.md` documents all reachable diagnostics and exit statuses including binary scenes, `scenario.target_invalid`, `scene.connection_invalid`, and `scenario.internal`.
- Follow-up completed: `wait_timer` now advances whole fixed-fps frames in both the runtime and oracle driver (proven in `timer-behavior`), `RuntimeServices.wait_frame_count` is covered by tests, and Node2D skew math clamps `acos` inputs to Godot's domain instead of propagating NaNs.
