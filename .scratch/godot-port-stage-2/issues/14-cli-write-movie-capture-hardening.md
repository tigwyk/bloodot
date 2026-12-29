# 14: CLI `--write-movie` and capture output hardening

**What to build:** `run --write-movie <base>.png` records a deterministic fixed-fps presentation run as numbered PNG frames plus a matching stereo WAV track from the root viewport, with capture/movie output paths validated outside the project and written atomically.

**Blocked by:** 02 (Capture seam and deterministic root viewport rendering), 03 (Windowed run, display settings, and window host), 07 (Camera2D, CanvasLayer, and root stretch framing), 10 (Audio streams, deterministic playback, and audio capture)

**Status:** resolved

- [x] `run --write-movie <base>.png` writes frame-numbered PNG files matching the executed frame count and a WAV audio track whose per-frame sample budget matches the project mix rate and fixed fps, for both headless and windowed runs.
- [x] Movie output uses the same canonical renderer and deterministic audio mixer as scenario captures, with deterministic file naming/order and byte-identical output across repeated runs.
- [x] Unsupported movie extensions/containers (such as `.avi` or `.ogv`), invalid paths, and capture paths inside the project or virtual project paths fail explicitly with documented diagnostics/exit statuses and no successful partial output.
- [x] Movie/capture writes use temporary files and atomic completion; output directories are created/handled deterministically, and failures leave no misleading successful capture or corrupt project state.
- [x] Scenario capture actions and CLI movie output share capture path validation/write behavior; project tree remains byte-for-byte unchanged.
- [x] Fixed-fps/movie option interactions are documented and tested, including default/overridden fps behavior and validation of invalid fps values.
- [x] Oracle capture comparison for a movie fixture verifies deterministic frame and audio parity; supported-surface/docs/provenance record the movie workflow.

## Comments

- Resolved on `integration/godot-stage-2`: `run --write-movie <base>.png` emits deterministic numbered root-viewport PNG frames plus canonical stereo WAV in headless and windowed runs, shares atomic capture path validation/writer with scenarios, rejects unsupported containers/invalid paths transactionally, and matches oracle-derived movie captures. Movie frames are staged in memory before atomic publication, so very long recordings are memory-bound (documented caveat).
