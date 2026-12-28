# 01: Headless walking skeleton

**What to build:** A Bloodot Blood workspace and the first end-to-end headless path. Running `bloodot run --headless --path <project>` loads a Godot project's settings and its main text scene containing a root `Node`, starts a `SceneTree`, advances one deterministic frame, writes a versioned newline-delimited JSON trace of project load, node creation, frame boundaries, and completion, and exits successfully. Missing project data, malformed scene data, and unsupported command-line options produce clear diagnostics and distinct nonzero exit statuses. A normal run leaves the project directory unchanged. Package boundaries are established now: pure Blood packages for core values, formats, and scene behavior, and a runtime package that owns host filesystem access; no FFI is admitted without a stated need.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] `bloodot run --headless --path <project>` loads a fixture `project.godot` and minimal text `.tscn` with a root `Node`, advances one frame, emits the documented trace events, and exits 0.
- [x] Missing project/settings/scene files and unsupported options emit stable diagnostics and distinct nonzero exit statuses; no silent fallback or partial run is reported as success.
- [x] The project tree digest is identical before and after the run.
- [x] Core, formats, and scene packages declare no FFI and no host capabilities; filesystem access is confined to the runtime package.
- [x] The workspace pins the Blood baseline and records the Godot reference revision; `blood check`, `blood lint`, and `blood test` pass for the packages created here.

## Comments

- Resolved on `integration/godot-stage-1`: `bloodot run` loads `project.godot` and the selected text `.tscn`, emits `run_started`, `project_loaded`, preorder `node_added` events for loaded nodes, `frame_started`/`frame_finished` pairs for `--quit-after`, and `run_finished`; diagnostics and exit statuses are covered by `runtime/main_tests.blood` and `runtime/cli_tests.blood`; no host capabilities or FFI in pure packages; project trees remain unchanged.
