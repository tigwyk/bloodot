# 01: Standard project settings and InputMap compatibility

**What to build:** Stop rejecting standard `project.godot` metadata at startup. Accept (or explicitly normalize with a trace diagnostic) benign display/rendering/physics settings used by real Godot projects, and parse keyboard/mouse/joypad InputMap event definitions so projects reach their scripts and scenes. Reserve `project.setting_unsupported` for settings that genuinely select unsupported observable behavior.

**Blocked by:** None

**Priority:** P0 — rank 1

**Status:** ready-for-agent

- [ ] Accept standard project settings observed in the compatibility corpus (and equivalent common settings), including `display/window/stretch/scale_mode`, `display/window/vsync/vsync_mode`, `rendering/renderer/rendering_method` and `.mobile` feature overrides, `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality`, `rendering/textures/default_filters/anisotropic_filtering_level`, `rendering/anti_aliasing/quality/msaa_3d`, `physics/common/physics_interpolation`, and `physics/3d/physics_engine` values such as `"Jolt Physics"`.
- [ ] Define and document a normalization policy: metadata-only settings are accepted with their configured values preserved; settings that model a non-default engine behavior (for example renderer or physics-engine preference) are accepted only with an explicit trace event/diagnostic recording the normalized supported behavior, or fail at use when behavior cannot be represented. `project.setting_unsupported` remains for settings that cannot be safely normalized.
- [ ] Project InputMap parsing accepts `InputEventKey`, `InputEventMouse*`, `InputEventJoypadButton`, `InputEventJoypadMotion`, and existing supported event object definitions in `[input]`, preserving event data (device, button/axis, deadzone, modifiers/keycodes) and rejecting only malformed/unsupported event types with stable diagnostics.
- [ ] The project writer round-trips accepted settings and InputMap definitions without dropping data; validation/run/scenario paths remain read-only and project trees stay byte-identical.
- [ ] Pure project tests cover accepted settings, normalization trace behavior, unsupported-setting boundaries, InputMap joypad/keyboard/mouse parsing, malformed inputs, and writer round-trips; add oracle-derived or scenario evidence for public project-setting/InputMap behavior where the pinned oracle supports it.
- [ ] Update `metadata/supported_surface.json`, generated surface/provenance, README/spec docs, and any new diagnostic/trace fields with evidence.
- [ ] Corpus strict `project validate` and `run` advance past project settings and InputMap for all nine projects; `pong`, `dodge-the-creeps`, and `serialization` no longer fail on joypad event definitions, and `kinematic-character-3d` reaches the next layer with Jolt/interpolation behavior documented honestly.
