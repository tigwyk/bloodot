# 04: Script-facing host I/O: FileAccess, JSON, and ConfigFile

**What to build:** Add the sandboxed host I/O and data serialization surface required by P0 projects: `FileAccess`, `JSON`, and script-facing `ConfigFile` load/save/value methods, including bounded object-bearing `store_var`/`get_var` for supported InputEvent objects.

**Blocked by:** None

**Priority:** P0 — rank 4

**Status:** ready-for-agent

- [ ] `FileAccess` supported surface: `file_exists`, `open(path, mode)`, `READ`/`WRITE`/`READ_WRITE` mode constants, `get_line`, `store_line`, `get_var(allow_objects)`, `store_var(value, full_objects)`, `store_string`, `close`, and error/null behavior on failed opens. `res://` is read-only in runtime/scenario runs; `user://` maps to the per-run isolated user directory; traversal/invalid schemes fail with stable diagnostics and bounded limits.
- [ ] `JSON` supported surface: `JSON.new()`, `parse(text)`, `parse_string(text)`, `get_data()`, `get_error_message()`, `get_error_line()`, `stringify(value)` with Godot-compatible numeric/string/array/dictionary conversions and malformed-input error results. Document any intentionally unsupported JSON features (for example object encoding) with stable diagnostics.
- [ ] Script-facing `ConfigFile` methods: `load(path)`, `save(path)`, `set_value(section, key, value)`, `get_value(section, key, default)`, preserving canonical text round-trip and transactional/sandboxed writes; unsupported object-bearing values fail explicitly.
- [ ] Object-bearing binary Variant encode/decode (`FileAccess.store_var(..., true)` / `get_var(true)`) supports the supported `InputEvent` object set used by `input-mapping/KeyPersistence.gd`, with bounds and safe failure for unsupported object classes; add pure codec tests and document format/provenance honestly (oracle comparison where the pinned oracle supports the same object encoding path).
- [ ] Focused pure/runtime/scenario tests cover file sandbox, close/read/write behavior, malformed JSON/ConfigFile, var round-trip including InputEvent objects, deterministic repeated runs, and no `res://` project mutation; add oracle-derived scenarios where the pinned oracle can run the same public API.
- [ ] Update supported-surface/manifest/capabilities/provenance/README evidence for the new classes, members, formats, diagnostics, and limits.
- [ ] Corpus `serialization` and `input-mapping` scripts compile/run past `FileAccess`/`JSON`/`ConfigFile` unsupported-class/member failures (subject to issues 01–03 and 06).
