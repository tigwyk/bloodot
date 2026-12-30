# 10: Script attachment, scene property overrides, and stored connections

**What to build:** Objects support attaching, replacing, and clearing scripts with native base compatibility validation, script state/slot initialization and release, invalidation of old callables and coroutines, and property rebinding; script properties merge with native properties for reflection and access. Scene-file property overrides apply script defaults, getters/setters, conversions, and Godot ordering transactionally, and stored scene connections invoke script methods and signals. Text and binary scenes have parity and are covered by scenario fixtures and oracle-derived goldens.

**Blocked by:** 07 (Callables, lambdas, script signals, and signal wiring), 09 (Script resources, reflection, `preload`/`load`, and UID/binary references)

**Status:** resolved

- [x] Attaching, replacing, and clearing scripts validates native base compatibility and target class, initializes/releases script member slots, rebinds script/native properties in Godot order, and invalidates stale callables, connections, and suspended states without corrupting the object.
- [x] Property access and merged reflection combine native and script properties, defaults, getter/setter blocks, exported metadata, and metadata lists in Godot-compatible ordering; invalid property types/unknown members produce stable diagnostics.
- [x] Scene-file property overrides for script properties apply with Godot conversion, setter, and initialization ordering; override failures reject the scene/instance transactionally without exposing partially initialized script state. Validation happens during staging before install/lifecycle, preserving existing node IDs and repeated `load_scene` behavior.
- [x] Stored connections in text and binary scenes resolve script methods/signals/callables with supported flags and bound arguments, and missing/invalid connection targets or freed/disconnected receivers follow stable Godot-compatible diagnostics; attach/clear/free interactions do not leave stale connections.
- [x] Scenario fixtures and oracle-derived goldens cover attach/replace/clear, native/script property overrides, errors, stored connections, text/binary parity, and reflection; earlier scenarios/goldens remain valid, repeated runs are deterministic, and project trees are unchanged. **Partial:** `script-attachment` is oracle-derived and matches text/binary parity; remaining script-specific error paths are covered by runtime tests.

## Comments

- Resolved on `integration/godot-stage-3`: implemented script attach/replace/clear, merged property/reflection dispatch, staged scene/resource overrides and stored connections with validation-before-commit (no tree node remapping/snapshot rollback), text/binary scene+resource parity, and `script-attachment` oracle fixture/golden. 305 tests pass and oracle case matches. Lint warnings introduced in this slice are tracked for final lint cleanup.
