# 04: Script-facing host I/O: FileAccess, JSON, and ConfigFile

**What to build:** Add the sandboxed host I/O and data serialization surface required by P0 projects: `FileAccess`, `JSON`, and script-facing `ConfigFile` load/save/value methods, including bounded object-bearing `store_var`/`get_var` for supported InputEvent objects.

**Blocked by:** None

**Priority:** P0 — rank 4

**Status:** resolved

- [x] `FileAccess` supported surface: `file_exists`, `open(path, mode)`, `READ`/`WRITE`/`READ_WRITE` mode constants, `get_line`, `store_line`, `get_var(allow_objects)`, `store_var(value, full_objects)`, `store_string`, `close`, and error/null behavior on failed opens. `res://` is read-only in runtime/scenario runs; `user://` maps to the per-run isolated user directory; traversal/invalid schemes fail with stable diagnostics and bounded limits.
- [x] `JSON` supported surface: `JSON.new()`, `parse(text)`, `parse_string(text)`, `get_data()`, `get_error_message()`, `get_error_line()`, `stringify(value)` with Godot-compatible numeric/string/array/dictionary conversions and malformed-input error results. Document any intentionally unsupported JSON features (for example object encoding) with stable diagnostics.
- [x] Script-facing `ConfigFile` methods: `load(path)`, `save(path)`, `set_value(section, key, value)`, `get_value(section, key, default)`, preserving canonical text round-trip and transactional/sandboxed writes; unsupported object-bearing values fail explicitly.
- [x] Object-bearing binary Variant encode/decode (`FileAccess.store_var(..., true)` / `get_var(true)`) supports the supported `InputEvent` object set used by `input-mapping/KeyPersistence.gd`, with bounds and safe failure for unsupported object classes; add pure codec tests and document format/provenance honestly (oracle comparison where the pinned oracle supports the same object encoding path).
- [x] Focused pure/runtime/scenario tests cover file sandbox, close/read/write behavior, malformed JSON/ConfigFile, var round-trip including InputEvent objects, deterministic repeated runs, and no `res://` project mutation; add oracle-derived scenarios where the pinned oracle can run the same public API.
- [x] Update supported-surface/manifest/capabilities/provenance/README evidence for the new classes, members, formats, diagnostics, and limits.
- [x] Corpus `serialization` and `input-mapping` scripts compile/run past `FileAccess`/`JSON`/`ConfigFile` unsupported-class/member failures (subject to issues 01–03 and 06).

Implementation notes:
- `formats/json.blood` implements the pure bounded JSON parser/stringifier (depth 32, 65,536 items, 1,048,576 string units, 4,194,304 input units); `JSON` objects are constructible in scripts and scenarios with `parse`, `parse_string`, `get_data`, `get_error_message`, `get_error_line`, `get_parsed_text` and `stringify`; non-JSON Variant values fail with `json.unsupported_type`.
- `runtime/host_io.blood` implements the sandboxed host adapter through the runtime capability-bearing `load_miss` trampoline: `FileAccess` static `file_exists`/`open`/`get_open_error` and instance `get_line`/`store_string`/`store_line`/`store_var`/`get_var`/`close`; `ConfigFile` script `load`/`save` and object-rejecting `set_value`; atomic writes via `std.sys.Fs.write_atomic`, `res://` read-only, `user://` through the runtime user data root (isolated by tests via fixed `HOME`/MemFs and by deployment environment), traversal/invalid scheme/outside-sandbox diagnostics, and file/open-handle limits (`io.limit_exceeded`).
- `net/serialize.blood` adds bounded full-object Variant encoding/decoding for `InputEventKey`, `InputEventMouseButton`, and `InputEventMouseMotion` matching the pinned oracle's property order/defaults/bytes; pure codec tests verify exact oracle payload hashes for default and populated objects and reject object-disabled/unsupported-class/object-ID paths.
- Oracle-derived `conformance/scenarios/stage6-host-io.json` + `fixtures/stage6-host-io/` matches the pinned Godot 4.9 oracle byte-for-byte in trace output for `FileAccess`/`JSON`/`ConfigFile` round-trips; `runtime/host_io_tests.blood` covers sandbox faults, limits, malformed JSON/ConfigFile, object rejection, deterministic repeated runs, and `res://` immutability.
- Corpus rerun: `input-mapping` and `serialization` no longer fail on `FileAccess`/`JSON`/`ConfigFile` unsupported class/member errors; their next blockers are scene/settings (`layout_mode`, `ProgressBar`) and GDScript/global-class issues (typed inference, `Player` cache), tracked by tickets 01–03 and 06–07.
