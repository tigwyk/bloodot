# 04: Project settings, VFS, user data, and cache

**What to build:** Complete project startup and file resolution. Parse `ConfigFile`-based `project.godot` settings and setting lookup, select the main scene from project settings or a `--scene` override, map `res://` to a read-only project view, and map `user://` to the Godot-compatible per-project user directory derived from project name and custom-user-dir settings. Runs use an isolated Bloodot cache directory, defaulting to the OS cache location and overridable by `--cache-dir`, keyed by source content hash and Bloodot version, written atomically through temporary files and rename. Corrupt or incomplete cache entries are discarded and rebuilt. Godot's editor cache and the project tree are never modified.

**Blocked by:** 03 (Godot value and container semantics)

**Status:** resolved

- [x] Main scene selection from project settings and `--scene` override resolve and run matching oracle scenarios, including `res://` paths.
- [x] `user://` resolves to the same location upstream Godot would use for the project's name and custom-user-dir settings, verified by scenario.
- [x] Project tree and Godot editor cache digests are unchanged after runs; all cache writes stay in the isolated cache directory and use content plus runtime version keys.
- [x] Interrupted or corrupt cache entries are discarded and rebuilt safely; repeated runs are idempotent and concurrent runs with distinct cache directories do not interfere.
- [x] Unsupported settings, paths, and command-line options produce diagnostics and nonzero status rather than silent fallback.

## Comments

- Resolved on `integration/godot-stage-1`: `formats/project.blood`, `runtime/vfs.blood`, and `runtime/cache.blood` implement project settings, `res://`/`user://` mapping, scene override, content+version cache keys, atomic writes, and corrupt-entry rebuild. `project-settings`, `custom-user-dir`, and `scene-override` scenarios match the oracle; `runtime/cache_tests.blood` covers isolation, corruption recovery, distinct cache dirs, and unchanged project/editor-cache trees.
