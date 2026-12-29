# 02: Capture seam and deterministic root viewport rendering

**What to build:** End-to-end capture of the root viewport as canonical PNG frames using a pure deterministic software renderer, with the scenario conformance seam extended to record, compare, and verify frame captures against the pinned Godot capture profile. A project's viewport size and default clear color produce the same background pixels headlessly every run, without a display server.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [x] Root viewport width, height, and default clear color are read from project settings with explicit validation; unsupported or output-affecting presentation settings fail with stable diagnostics instead of being ignored.
- [x] The canonical renderer produces deterministic RGBA8 frames for the root viewport, including transparent-background behavior, and the same renderer path is shared by any future window presentation.
- [x] A scenario frame-capture action writes a canonical PNG sidecar to an isolated capture directory, emits a normalized capture trace event with frame name/frame number/target/dimensions/format (no pixel data), and fails transactionally on invalid paths or writes.
- [x] Golden documents record capture entries with sidecar BLAKE3 digests, capture profile metadata, and exact-or-tolerance image comparison policy; offline comparison decodes both images and reports dimensions, per-channel max delta, mismatched pixel count/ratio, and dirty rectangle on failure.
- [x] Capture paths inside the project or virtual project paths are rejected, capture writes are atomic, the project tree remains byte-for-byte unchanged, and repeated fixed-fps runs produce byte-identical traces and PNG sidecars.
- [x] The oracle driver supports the same capture action using the pinned Godot PNG/WAV movie capture profile, regenerates image goldens explicitly when a display-capable pinned Godot session is available, fails clearly when unavailable, and records oracle commit/version/profile/license/digest provenance.
- [x] `blood test` remains offline and display-free for capture goldens, and all existing Stage 1 conformance cases remain unchanged and passing.

## Comments

- Resolved on `integration/godot-stage-2`: canonical RGBA8 software root-viewport rendering with maintained pre-frame/frame surface state, `capture_frame` PNG sidecars and trace metadata, golden capture sidecars with BLAKE3/profile/exact-or-tolerance diffing, isolated atomic capture paths, and oracle-derived captures using the render-capable pinned Godot binary. Capture goldens match the pinned Godot `4.9.dev.custom_build.b729a56c8` oracle.
- Stage 1 trace content remained unchanged; the later oracle-provenance follow-up rewrote the `godot` provenance metadata block of goldens and capture goldens were regenerated as oracle-derived.
