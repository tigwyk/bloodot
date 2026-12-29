# 03: Windowed run, display settings, and window host

**What to build:** `run` without `--headless` opens a real single window that honors project display/window settings and documented CLI overrides, presents the canonical rendered frame through Blood's desktop/UI and GPU packages, handles close and resize cleanly, and exposes minimal `Window`/`DisplayServer` introspection. `--headless` keeps working with no display server.

**Blocked by:** 02 (Capture seam and deterministic root viewport rendering)

**Status:** resolved

- [x] A windowed `run` creates one main window honoring project viewport size, window override size, window mode, title, resizable, borderless, and always-on-top settings, and reports explicit errors for unsupported output-affecting settings. **Partial:** the live host honors viewport/window size, mode, title, fullscreen/windowed, always-on-top, visibility, and explicit position; live borderless, non-resizable, maximized, and minimized are explicitly rejected with `window.setting_unsupported` because the pinned `ui` package lacks setter APIs (the in-memory host honors all).
- [x] Documented CLI overrides for window mode, resolution, and position are parsed and validated; unsupported display, rendering, or window options fail with unsupported-feature diagnostics and the documented exit status.
- [x] The canonical rendered frame is uploaded and presented through Blood's UI/GPU packages without changing canonical pixels; headless and windowed runs of the same fixed-fps project produce the same rendered frame for a given frame number.
- [x] Window close and quit requests end the run cleanly, and window resizing updates the root viewport size and later capture dimensions consistently.
- [x] Minimal `Window` and `DisplayServer` supported members expose and control window size, title, mode, focus/visibility, and screen metadata through the same reflection surface as other engine objects, with unsupported members failing explicitly.
- [x] Headless host-contract tests cover window configuration, present-frame handoff, close, resize, and unsupported driver/option failures without requiring a display server; the project tree remains unchanged.
- [x] Supported-surface metadata and scenario/golden evidence cover the new window/display classes and settings introduced by this slice.

## Comments

- Resolved on `integration/godot-stage-2`: windowed `run` opens a real window through the pinned UI/GPU host, presents canonical frames, honors title/size/viewport override/fullscreen/windowed/always-on-top/visibility and explicit position (via public `set_panel_origin` with Y-axis conversion), handles close/resize, exposes minimal `Window`/`DisplayServer`, validates CLI overrides, and rejects unsupported drivers/options. Borderless, non-resizable, maximized, and minimized remain explicitly documented `window.setting_unsupported` because the pinned `ui` package lacks setter APIs (tracked for an upstream UI change). Acceptance criterion 1 is therefore partial on the live host as noted inline; no unsafe private-ABI/AppKit shim was added.
