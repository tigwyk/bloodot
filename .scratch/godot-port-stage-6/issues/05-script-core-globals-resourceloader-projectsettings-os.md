# 05: Script core globals: ResourceLoader, ProjectSettings, and safe OS subset

**What to build:** Expose the script-facing engine classes required by P0 projects without opening unsandboxed host access: `ResourceLoader.load/exists`, `ProjectSettings.get_setting/globalize_path`, and the minimal `OS` class/query surface used by P0 scripts.

**Blocked by:** None

**Priority:** P0 — rank 5

**Status:** ready-for-agent

- [ ] `ResourceLoader.load(path, type_hint, cache_mode)` and `ResourceLoader.exists(path, type_hint)` integrate with the existing transactional resource loader/cache, preserve supported type hints/cache modes, reject unsafe paths/malformed resources with stable diagnostics, and keep `res://` read-only. Cover `autoload/global.gd`'s `ResourceLoader.load(path)` + `PackedScene.instantiate()` path.
- [ ] `ProjectSettings.get_setting(name, default)` reads effective project settings with Godot-compatible defaults/typed values; `ProjectSettings.globalize_path(path)` maps `res://` and `user://` to sandboxed paths without exposing host paths in traces; unsupported settings/actions fail with stable diagnostics.
- [ ] Minimal `OS` script surface required for P0 compilation/reflection: read-only host queries used by corpus (`has_feature`, `get_name`, environment queries as scoped) and `shell_open` bound such that the method compiles/reflects but unsafe host launch fails with a documented stable diagnostic (or is explicitly gated). No network/process/environment mutation from scripts.
- [ ] Deterministic tests cover ResourceLoader load/exists (cached and uncached, missing/malformed, path safety), ProjectSettings lookup/default/globalize behavior, and OS query/unsupported-action behavior across repeated runs; add oracle-derived scenarios where pinned Godot supports the same public API.
- [ ] Update supported-surface metadata/capabilities/provenance/docs/limits/diagnostics evidence for all newly claimed classes/members.
- [ ] Corpus `autoload` and `serialization` scripts advance past ResourceLoader/ProjectSettings/OS native-class failures (subject to issues 01–04 and 06–07).
