# 03: Godot value and container semantics

**What to build:** Godot's observable value semantics through the public API and scenario seam: UTF-32 `GodotString` behavior, interned `StringName`, `NodePath` segment semantics, a closed `Variant` sum, typed `Array` and `Dictionary` constraints, numeric conversions, and shared handle-backed storage for `Array`, `Dictionary`, and `Packed*Array`. Assignment aliases container storage; `duplicate()` makes independent storage; malformed text values produce diagnostics instead of traps. `ConfigFile` text parsing and value access (`parse`, `get_value`, `get_sections`) are exposed as the first public object API so the container conformance scenario can obtain real values. No Blood-native string or container type is used as a Godot-visible value.

**Blocked by:** 02 (Scenario conformance seam and oracle goldens)

**Status:** ready-for-agent

- [ ] A conformance scenario obtains `Array`, `Dictionary`, and `PackedByteArray` values from a `ConfigFile` fixture, assigns each to a second scenario variable, mutates through one name, and snapshots both names to prove shared storage matches the oracle.
- [ ] The same scenario proves `duplicate()` returns independent container storage.
- [ ] String length/indexing/comparison, `StringName` interning and equality, `NodePath` segments, numeric conversion boundaries, and typed container acceptance/rejection match oracle scenarios.
- [ ] Malformed ConfigFile and text Variant values produce diagnostics without trapping; pure codec tests cover truncation, wrong types, extreme numbers, and escaping edge cases.
- [ ] Container storage is explicit engine state with no hidden Blood reference counting or copy-on-write, and `ConfigFile` value access is usable through the public API on both engines.
